class_name ConstructionSystem
extends RefCounted

## Footprint validation, atomic foundation placement, staged construction (0/33/100%),
## cancel refunds, and destruction cleanup (docs/gameplay.md & balancing.md).

enum Stage {
	STAKES = 0,   # >= 0%
	FRAME = 1,    # >= 33%
	FINISHED = 2, # == 100%
}

const FRAME_THRESHOLD: float = 0.33
const MAX_BUILDERS: int = 3

var foundations: Dictionary = {} # building_id -> state dict


func clear() -> void:
	foundations.clear()


static func rotated_size(base_size: Vector2i, quarter_turns: int) -> Vector2i:
	var turns := absi(quarter_turns) % 4
	if turns == 1 or turns == 3:
		return Vector2i(base_size.y, base_size.x)
	return base_size


func validate_placement(
	owner_id: int,
	def: BuildingDef,
	origin: Vector2i,
	quarter_turns: int,
	grid: NavGrid,
	eco: EconomySystem,
	has_vision: bool = true
) -> Dictionary:
	if def == null:
		return {"valid": false, "reason": "unknown_building"}
	if not has_vision:
		return {"valid": false, "reason": "not_visible"}

	var sz := rotated_size(def.footprint, quarter_turns)
	for dy in range(sz.y):
		for dx in range(sz.x):
			var c := Vector2i(origin.x + dx, origin.y + dy)
			if not grid.is_in_bounds(c):
				return {"valid": false, "reason": "out_of_bounds"}
			if grid.get_cell_type(c) != NavGrid.CellType.DRY:
				return {"valid": false, "reason": "not_dry_land"}
			if grid.is_reserved(c):
				return {"valid": false, "reason": "footprint_blocked"}

	for res_key in def.cost.keys():
		var need := int(def.cost[res_key])
		var have := eco.get_stock(owner_id, StringName(res_key))
		if have < need:
			return {"valid": false, "reason": "insufficient_%s" % String(res_key)}

	return {"valid": true, "reason": "ok", "size": sz}


func place_foundation(
	building_id: int,
	owner_id: int,
	def: BuildingDef,
	origin: Vector2i,
	quarter_turns: int,
	grid: NavGrid,
	eco: EconomySystem,
	has_vision: bool = true
) -> Dictionary:
	# Recheck validity on execution before charging or reserving
	var check := validate_placement(owner_id, def, origin, quarter_turns, grid, eco, has_vision)
	if not bool(check["valid"]):
		return {"placed": false, "reason": check["reason"]}

	var sz: Vector2i = check["size"]
	if not grid.reserve_footprint(origin, sz, building_id, true):
		return {"placed": false, "reason": "footprint_blocked"}

	# Charge cost atomically
	for res_key in def.cost.keys():
		var k := StringName(res_key)
		var need := int(def.cost[res_key])
		eco.stocks[owner_id][k] = eco.get_stock(owner_id, k) - need

	var paid_cost := def.cost.duplicate(true)
	foundations[building_id] = {
		"id": building_id,
		"owner_id": owner_id,
		"def_id": def.id,
		"origin": origin,
		"size": sz,
		"quarter_turns": absi(quarter_turns) % 4,
		"build_time_s": maxf(0.05, def.build_time_s),
		"paid_cost": paid_cost,
		"progress": 0.0,
		"stage": Stage.STAKES,
		"hp": maxi(1, int(ceil(float(def.hp) * 0.1))),
		"max_hp": def.hp,
		"finished": false,
	}
	return {"placed": true, "reason": "ok", "size": sz}


func advance_build(building_id: int, dt_s: float, worker_count: int) -> Dictionary:
	if not foundations.has(building_id):
		return {"exists": false}
	var f: Dictionary = foundations[building_id]
	if bool(f["finished"]) or worker_count <= 0 or dt_s <= 0.0:
		return f

	# 1 worker = 1.0x speed; up to 2 helpers add +0.5x each (max 2.0x)
	var clamped := mini(worker_count, MAX_BUILDERS)
	var speed_mult := 1.0 + float(maxi(0, clamped - 1)) * 0.5
	var delta_prog := (dt_s * speed_mult) / float(f["build_time_s"])
	var prog := minf(1.0, float(f["progress"]) + delta_prog)
	f["progress"] = prog

	if prog >= 1.0 - 1e-6:
		f["progress"] = 1.0
		f["stage"] = Stage.FINISHED
		f["finished"] = true
		f["hp"] = int(f["max_hp"])
	elif prog >= FRAME_THRESHOLD - 1e-6:
		f["stage"] = Stage.FRAME
		f["hp"] = maxi(int(f["hp"]), int(round(float(f["max_hp"]) * prog)))
	else:
		f["stage"] = Stage.STAKES
		f["hp"] = maxi(int(f["hp"]), int(round(float(f["max_hp"]) * maxf(0.1, prog))))

	return f


func cancel_foundation(building_id: int, grid: NavGrid, eco: EconomySystem) -> Dictionary:
	if not foundations.has(building_id):
		return {"cancelled": false, "reason": "unknown_building", "refund": {}}
	var f: Dictionary = foundations[building_id]
	if bool(f["finished"]):
		return {"cancelled": false, "reason": "already_finished", "refund": {}}

	var unbuilt_frac := maxf(0.0, 1.0 - float(f["progress"]))
	var owner_id := int(f["owner_id"])
	var paid: Dictionary = f["paid_cost"]
	var refund: Dictionary = {}

	for res_key in paid.keys():
		var k := StringName(res_key)
		var amount := int(floor(float(int(paid[res_key])) * unbuilt_frac + 1e-6))
		if amount > 0:
			refund[k] = amount
			eco.stocks[owner_id][k] = eco.get_stock(owner_id, k) + amount

	var freed := grid.release_footprint(f["origin"], f["size"], building_id)
	foundations.erase(building_id)
	return {"cancelled": true, "reason": "ok", "refund": refund, "freed_cells": freed}


func destroy_foundation(building_id: int, grid: NavGrid) -> int:
	if not foundations.has(building_id):
		return 0
	var f: Dictionary = foundations[building_id]
	var freed := grid.release_footprint(f["origin"], f["size"], building_id)
	foundations.erase(building_id)
	return freed
