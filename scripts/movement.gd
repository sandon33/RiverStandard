class_name MovementSystem
extends RefCounted

## Deterministic squad movement with formation slot allocation, ford compression,
## line restoration, and strict blocked-cell avoidance (docs/gameplay.md & architecture.md).

enum Formation {
	LINE = 0,
	COLUMN = 1,
	SQUARE = 2,
}

const MAX_STALL_TICKS: int = 20
const MAX_REPLAN_ATTEMPTS: int = 3

var blocked_cell_entries: int = 0
var _groups: Dictionary = {} # group_id -> Dictionary
var _unit_state: Dictionary = {} # unit_id -> Dictionary


func clear() -> void:
	blocked_cell_entries = 0
	_groups.clear()
	_unit_state.clear()


static func allocate_formation_slots(
	unit_ids: Array[int],
	target_cell: Vector2i,
	facing: Vector2,
	formation: Formation,
	grid: NavGrid
) -> Dictionary:
	var n := unit_ids.size()
	var result: Dictionary = {}
	if n == 0:
		return result

	var fwd := facing.normalized() if facing.length_squared() > 0.0001 else Vector2(1.0, 0.0)
	var right := Vector2(-fwd.y, fwd.x)

	var cols := 1
	match formation:
		Formation.LINE:
			cols = maxi(1, int(ceil(float(n) / 2.0))) # Wide frontage (e.g. 6x2 for 12)
		Formation.COLUMN:
			cols = mini(2, n) # Narrow frontage (e.g. 2x6 for 12) to fit fords
		Formation.SQUARE:
			cols = maxi(1, int(ceil(sqrt(float(n)))))

	var rows := int(ceil(float(n) / float(cols)))
	var used: Dictionary = {}
	var sorted_ids := unit_ids.duplicate()
	sorted_ids.sort()

	for i in range(sorted_ids.size()):
		var col := i % cols
		var row := int(i / cols)
		var lateral := (float(col) - float(cols - 1) * 0.5)
		var depth := (float(row) - float(rows - 1) * 0.5)
		# Line spreads laterally (perpendicular to facing); Column spreads along facing
		var offset_2d := (right * lateral - fwd * depth) * (1.6 / grid.cell_size_m)
		var ideal := Vector2i(
			target_cell.x + int(round(offset_2d.x)),
			target_cell.y + int(round(offset_2d.y))
		)
		var chosen := _nearest_free_walkable_cell(ideal, grid, used)
		used[chosen] = true
		result[sorted_ids[i]] = chosen

	return result


func issue_group_move(
	group_id: int,
	unit_ids: Array[int],
	target_cell: Vector2i,
	formation: Formation,
	grid: NavGrid,
	entities: Dictionary,
	fallback_speed_mps: float = 3.0
) -> Dictionary:
	if unit_ids.is_empty():
		return {"accepted": false, "reason": "empty_group"}

	var centroid_world := Vector3.ZERO
	var valid_ids: Array[int] = []
	var slowest_speed := INF
	for uid in unit_ids:
		if not entities.has(uid):
			continue
		var rec: Dictionary = entities[uid]
		centroid_world += rec.get("position", Vector3.ZERO)
		var spd := float(rec.get("speed_mps", fallback_speed_mps))
		slowest_speed = minf(slowest_speed, spd)
		valid_ids.append(uid)

	if valid_ids.is_empty():
		return {"accepted": false, "reason": "no_valid_units"}
	if slowest_speed == INF:
		slowest_speed = fallback_speed_mps

	centroid_world /= float(valid_ids.size())
	var start_cell := grid.world_to_cell(centroid_world)
	var delta := Vector2(target_cell.x - start_cell.x, target_cell.y - start_cell.y)
	var facing := delta.normalized() if delta.length_squared() > 0.0001 else Vector2(1.0, 0.0)

	var final_slots := allocate_formation_slots(valid_ids, target_cell, facing, formation, grid)
	var coarse_path := grid.find_path(start_cell, target_cell)
	if coarse_path.is_empty():
		return {"accepted": false, "reason": "unreachable"}

	# Remove reassigned units from any previous group and prune emptied groups
	var empty_gids: Array = []
	for old_gid in _groups.keys():
		if old_gid == group_id:
			continue
		var old_grp: Dictionary = _groups[old_gid]
		var old_uids: Array = old_grp["unit_ids"]
		for uid in valid_ids:
			old_uids.erase(uid)
		if old_uids.is_empty():
			empty_gids.append(old_gid)
	for egid in empty_gids:
		_groups.erase(egid)

	_groups[group_id] = {
		"group_id": group_id,
		"unit_ids": valid_ids,
		"target_cell": target_cell,
		"facing": facing,
		"desired_formation": formation,
		"active_formation": formation,
		"speed_mps": slowest_speed,
		"final_slots": final_slots,
		"coarse_path": coarse_path,
		"compressed_ever": false,
		"restored_after_choke": false,
	}

	# Give each unit an individual staggered path to its assigned slot
	for uid in valid_ids:
		var rec: Dictionary = entities[uid]
		var u_pos: Vector3 = rec.get("position", Vector3.ZERO)
		var u_cell := grid.world_to_cell(u_pos)
		var slot_cell: Vector2i = final_slots[uid]
		var u_path := grid.find_path(u_cell, slot_cell)
		_unit_state[uid] = {
			"group_id": group_id,
			"slot_cell": slot_cell,
			"path": u_path,
			"path_index": 0,
			"arrived": u_path.size() <= 1,
			"unreachable": u_path.is_empty(),
			"stalled_ticks": 0,
			"replan_attempts": 0,
			"in_choke": false,
		}

	return {
		"accepted": true,
		"reason": "ok",
		"slot_count": final_slots.size(),
		"speed_mps": slowest_speed,
	}


func get_group_state(group_id: int) -> Dictionary:
	return _groups.get(group_id, {})


func get_unit_state(unit_id: int) -> Dictionary:
	return _unit_state.get(unit_id, {})


func step(dt_s: float, grid: NavGrid, entities: Dictionary) -> Dictionary:
	var active := 0
	var arrived := 0

	for gid in _groups.keys():
		var grp: Dictionary = _groups[gid]
		var speed_mps: float = grp["speed_mps"]
		var any_in_choke := false
		var grp_arrived := 0
		var uids: Array = grp["unit_ids"]

		for uid in uids:
			if not _unit_state.has(uid) or not entities.has(uid):
				continue
			var st: Dictionary = _unit_state[uid]
			# Double-safety: never step a unit from a stale group
			if int(st.get("group_id", -1)) != int(gid):
				continue
			var rec: Dictionary = entities[uid]
			var pos: Vector3 = rec.get("position", Vector3.ZERO)
			var cur_cell := grid.world_to_cell(pos)

			if not grid.is_walkable(cur_cell):
				blocked_cell_entries += 1

			if bool(st["unreachable"]):
				continue
			if bool(st["arrived"]):
				grp_arrived += 1
				arrived += 1
				continue

			active += 1
			var path: Array = st["path"]
			var p_idx: int = int(st["path_index"])
			if p_idx >= path.size():
				st["arrived"] = true
				grp_arrived += 1
				arrived += 1
				continue

			var wp_cell: Vector2i = path[p_idx]
			if not grid.is_walkable(wp_cell):
				st["stalled_ticks"] = int(st["stalled_ticks"]) + 1
				if int(st["stalled_ticks"]) >= MAX_STALL_TICKS:
					st["stalled_ticks"] = 0
					st["replan_attempts"] = int(st["replan_attempts"]) + 1
					if int(st["replan_attempts"]) >= MAX_REPLAN_ATTEMPTS:
						st["unreachable"] = true
					else:
						var new_path := grid.find_path(cur_cell, st["slot_cell"])
						if new_path.is_empty():
							st["unreachable"] = true
						else:
							st["path"] = new_path
							st["path_index"] = 0
				continue

			# Carry the unused part of the tick across cell centres. A fixed
			# arrival tolerance gives an unintended speed bonus on a fine grid.
			var remaining := speed_mps * dt_s
			var next_pos := pos
			while p_idx < path.size() and remaining > .000001:
				if not grid.is_walkable(path[p_idx]):
					break
				var waypoint := grid.cell_to_world(path[p_idx])
				var distance := next_pos.distance_to(waypoint)
				next_pos = next_pos.move_toward(waypoint,remaining)
				remaining -= distance
				if remaining >= 0.0:
					p_idx += 1
			st["path_index"] = p_idx
			if p_idx == path.size():
				st["arrived"] = true
				grp_arrived += 1
				arrived += 1

			var next_cell := grid.world_to_cell(next_pos)
			if grid.is_walkable(next_cell):
				rec["position"] = next_pos
				st["stalled_ticks"] = 0
				if grid.get_cell_type(next_cell) == NavGrid.CellType.FORD:
					st["in_choke"] = true
					any_in_choke = true
				else:
					st["in_choke"] = false
			else:
				st["stalled_ticks"] = int(st["stalled_ticks"]) + 1

		# Compress formation to COLUMN inside a ford; restore desired formation after exit
		if any_in_choke:
			grp["active_formation"] = Formation.COLUMN
			grp["compressed_ever"] = true
		elif bool(grp["compressed_ever"]) and grp["active_formation"] == Formation.COLUMN:
			grp["active_formation"] = grp["desired_formation"]
			grp["restored_after_choke"] = true

	return {
		"active_units": active,
		"arrived_units": arrived,
		"blocked_cell_entries": blocked_cell_entries,
	}


static func _nearest_free_walkable_cell(
	ideal: Vector2i,
	grid: NavGrid,
	used: Dictionary
) -> Vector2i:
	if grid.is_walkable(ideal) and not used.has(ideal):
		return ideal
	for radius in range(1, 16):
		var best_cell := ideal
		var best_d2 := INF
		var found := false
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if abs(dx) != radius and abs(dy) != radius:
					continue
				var c := Vector2i(ideal.x + dx, ideal.y + dy)
				if not grid.is_walkable(c) or used.has(c):
					continue
				var d2 := float(dx * dx + dy * dy)
				if d2 < best_d2:
					best_d2 = d2
					best_cell = c
					found = true
		if found:
			return best_cell
	return ideal
