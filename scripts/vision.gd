class_name VisionSystem
extends RefCounted

## Per-team visibility masks (UNKNOWN / EXPLORED / VISIBLE), ridge blocking,
## immediate dead-observer removal, dated structure silhouettes, and single-source
## filtering for hover, audio, minimap, target list, and AI (docs/maps.md).

enum VisibilityState {
	UNKNOWN = 0,
	EXPLORED = 1,
	VISIBLE = 2,
}

const UPDATE_INTERVAL_TICKS: int = 4

var width: int = 192
var height: int = 192
var cell_size_m: float = 2.0

var _explored: Dictionary = {} # team_id -> PackedByteArray
var _current_count: Dictionary = {} # team_id -> PackedInt32Array
var _observers: Dictionary = {} # observer_id -> {id, team_id, cell, sight_cells, alive}
var _ridges: PackedByteArray
var _ridge_count := 0
var _fog_bytes: Dictionary = {}
var _structure_memory: Dictionary = {} # team_id -> Dictionary[entity_id, Dictionary]
var _ticks_since_update: int = 0


func _init(grid_width: int = 192, grid_height: int = 192, p_cell_size_m: float = 2.0) -> void:
	width = grid_width
	height = grid_height
	cell_size_m = p_cell_size_m
	_ridges = PackedByteArray()
	_ridges.resize(width * height)


func clear() -> void:
	_fog_bytes.clear()
	_ridge_count = 0
	_explored.clear()
	_current_count.clear()
	_observers.clear()
	_structure_memory.clear()
	_ridges.fill(0)
	_ticks_since_update = 0


func set_ridge(cell: Vector2i, blocked: bool) -> void:
	if _in_bounds(cell):
		var i := _idx(cell)
		var value := 1 if blocked else 0
		_ridge_count += value - _ridges[i]
		_ridges[i] = value


func register_observer(observer_id: int, team_id: int, cell: Vector2i, sight_m: float) -> void:
	_ensure_team(team_id)
	var sight_cells := maxi(1, int(ceil(sight_m / cell_size_m)))
	var obs := {
		"id": observer_id,
		"team_id": team_id,
		"cell": cell,
		"sight_cells": sight_cells,
		"alive": true,
	}
	_observers[observer_id] = obs
	_stamp_observer(obs, 1)


func move_observer(observer_id: int, new_cell: Vector2i) -> void:
	if not _observers.has(observer_id):
		return
	var obs: Dictionary = _observers[observer_id]
	if obs["cell"] == new_cell or not bool(obs["alive"]):
		return
	_stamp_observer(obs, -1)
	obs["cell"] = new_cell
	_stamp_observer(obs, 1)


func remove_observer_immediately(observer_id: int) -> void:
	if not _observers.has(observer_id):
		return
	var obs: Dictionary = _observers[observer_id]
	if bool(obs["alive"]):
		_stamp_observer(obs, -1)
		obs["alive"] = false
	_observers.erase(observer_id)


func step_tick(entities: Dictionary, current_tick: int) -> void:
	_ticks_since_update += 1
	if _ticks_since_update < UPDATE_INTERVAL_TICKS:
		return
	_ticks_since_update = 0
	refresh_structure_memory(entities, current_tick)


func get_cell_state(team_id: int, cell: Vector2i) -> VisibilityState:
	if not _in_bounds(cell):
		return VisibilityState.UNKNOWN
	_ensure_team(team_id)
	var i := _idx(cell)
	if (_current_count[team_id] as PackedInt32Array)[i] > 0:
		return VisibilityState.VISIBLE
	if (_explored[team_id] as PackedByteArray)[i] != 0:
		return VisibilityState.EXPLORED
	return VisibilityState.UNKNOWN


func is_cell_visible(team_id: int, cell: Vector2i) -> bool:
	return get_cell_state(team_id, cell) == VisibilityState.VISIBLE


func is_cell_explored(team_id: int, cell: Vector2i) -> bool:
	return get_cell_state(team_id, cell) != VisibilityState.UNKNOWN


func refresh_structure_memory(entities: Dictionary, current_tick: int) -> void:
	for team_id in _explored.keys():
		if not _structure_memory.has(team_id):
			_structure_memory[team_id] = {}
		var mem: Dictionary = _structure_memory[team_id]
		for eid in entities.keys():
			var rec: Dictionary = entities[eid]
			if not bool(rec.get("is_structure", false)):
				continue
			if int(rec.get("owner_id", -1)) == int(team_id):
				continue
			var cell: Vector2i = rec.get("cell", Vector2i.ZERO)
			if is_cell_visible(int(team_id), cell):
				mem[eid] = {
					"entity_id": int(eid),
					"def_id": rec.get("def_id", &""),
					"owner_id": int(rec.get("owner_id", -1)),
					"cell": cell,
					"last_seen_tick": current_tick,
				}


## Single-source observation filter used by hover, audio, minimap, target list, and AI.
func get_permitted_view(team_id: int, entities: Dictionary, current_tick: int) -> Dictionary:
	_ensure_team(team_id)
	refresh_structure_memory(entities, current_tick)

	var visible_units: Array[int] = []
	var hoverable: Array[int] = []
	var audio_emitters: Array[int] = []
	var minimap_blips: Array[Dictionary] = []
	var target_list: Array[int] = []

	var ids := entities.keys()
	ids.sort()
	for eid in ids:
		var rec: Dictionary = entities[eid]
		var owner_id := int(rec.get("owner_id", -1))
		var cell: Vector2i = rec.get("cell", Vector2i.ZERO)
		var is_struct := bool(rec.get("is_structure", false))

		if owner_id == team_id or is_cell_visible(team_id, cell):
			hoverable.append(int(eid))
			audio_emitters.append(int(eid))
			minimap_blips.append({"entity_id": int(eid), "owner_id": owner_id, "cell": cell, "stale": false})
			if not is_struct:
				visible_units.append(int(eid))
			if owner_id != team_id:
				target_list.append(int(eid))

	# Retain dated silhouettes for previously seen enemy structures no longer in vision
	var silhouettes: Array[Dictionary] = []
	var mem: Dictionary = _structure_memory.get(team_id, {})
	for sid in mem.keys():
		var snap: Dictionary = mem[sid]
		if not is_cell_visible(team_id, snap["cell"]):
			silhouettes.append(snap.duplicate())
			minimap_blips.append({
				"entity_id": int(sid),
				"owner_id": int(snap["owner_id"]),
				"cell": snap["cell"],
				"stale": true,
				"last_seen_tick": int(snap["last_seen_tick"]),
			})

	return {
		"visible_units": visible_units,
		"hoverable": hoverable,
		"audio_emitters": audio_emitters,
		"minimap_blips": minimap_blips,
		"target_list": target_list,
		"structure_silhouettes": silhouettes,
	}


func _stamp_observer(obs: Dictionary, delta: int) -> void:
	var team_id := int(obs["team_id"])
	var origin: Vector2i = obs["cell"]
	var r := int(obs["sight_cells"])
	var r2 := r * r
	var counts: PackedInt32Array = _current_count[team_id]
	var explored: PackedByteArray = _explored[team_id]
	var mask: PackedByteArray = _fog_bytes[team_id]

	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r2:
				continue
			var c := Vector2i(origin.x + dx, origin.y + dy)
			if not _in_bounds(c):
				continue
			if _ridge_count > 0 and _is_blocked_by_ridge(origin, c):
				continue
			var i := _idx(c)
			counts[i] = maxi(0, counts[i] + delta)
			if delta > 0:
				explored[i] = 1
			mask[i] = 255 if counts[i] > 0 else 128

	_current_count[team_id] = counts
	_explored[team_id] = explored


func _is_blocked_by_ridge(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	var steps := maxi(abs(to_cell.x - from_cell.x), abs(to_cell.y - from_cell.y))
	if steps <= 1:
		return false
	for s in range(1, steps):
		var t := float(s) / float(steps)
		var cx := int(round(lerpf(float(from_cell.x), float(to_cell.x), t)))
		var cy := int(round(lerpf(float(from_cell.y), float(to_cell.y), t)))
		if _ridges[cy * width + cx] != 0:
			return true
	return false


func fog_bytes(team_id: int) -> PackedByteArray:
	_ensure_team(team_id)
	return _fog_bytes[team_id]


func _ensure_team(team_id: int) -> void:
	if not _explored.has(team_id):
		var e := PackedByteArray()
		e.resize(width * height)
		_explored[team_id] = e
		_fog_bytes[team_id] = e.duplicate()
	if not _current_count.has(team_id):
		var c := PackedInt32Array()
		c.resize(width * height)
		_current_count[team_id] = c


func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < width and cell.y >= 0 and cell.y < height


func _idx(cell: Vector2i) -> int:
	return cell.y * width + cell.x
