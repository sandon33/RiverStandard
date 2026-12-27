class_name GovernorAI
extends RefCounted

## Ranked enemy AI governor matching docs/ai.md.
## Plans every 4s (Easy), 2s (Standard), or 1s (Hard) using only permitted observations.

enum Difficulty {
	EASY = 0,
	STANDARD = 1,
	HARD = 2,
}

const PLAN_INTERVAL_S: Dictionary = {
	Difficulty.EASY: 4.0,
	Difficulty.STANDARD: 2.0,
	Difficulty.HARD: 1.0,
}

var owner_id: int = 2
var difficulty: Difficulty = Difficulty.STANDARD
var plan_timer_s: float = 0.0
var has_yard: bool = false
var yard_id: int = -1
var hall_id: int = -1
var house_count: int = 0
var guards_trained: int = 0
var bows_trained: int = 0
var scouts_sent: int = 0
var raid_orders: Array[Dictionary] = []
var rejected_actions: Array[Dictionary] = []
var first_deposit_time_s: float = -1.0
var elapsed_s: float = 0.0
var _next_bldg_id: int = 5000
var _house_sites_used: int = 0


func setup(p_owner_id: int, p_hall_id: int, p_difficulty: Difficulty = Difficulty.STANDARD) -> void:
	owner_id = p_owner_id
	hall_id = p_hall_id
	difficulty = p_difficulty
	plan_timer_s = 0.0
	has_yard = false
	yard_id = -1
	house_count = 0
	guards_trained = 0
	bows_trained = 0
	scouts_sent = 0
	raid_orders.clear()
	rejected_actions.clear()
	first_deposit_time_s = -1.0
	elapsed_s = 0.0
	_next_bldg_id = 5000
	_house_sites_used = 0


func step(
	dt_s: float,
	defs: Definitions,
	grid: NavGrid,
	eco: EconomySystem,
	cs: ConstructionSystem,
	prod: ProductionSystem,
	state: MatchState,
	enemy_hall_cell: Vector2i,
	scout_targets: Array[Vector2i],
	threat_near_hall: bool = false
) -> Array[Dictionary]:
	elapsed_s += dt_s
	if first_deposit_time_s < 0.0 and eco.deposited_events > 0:
		first_deposit_time_s = elapsed_s

	# Finish any active AI foundations (1 builder assumed assigned while building)
	for bid in cs.foundations.keys():
		var f: Dictionary = cs.foundations[bid]
		if int(f["owner_id"]) != owner_id or bool(f["finished"]):
			continue
		var updated := cs.advance_build(bid, dt_s, 1)
		if bool(updated["finished"]):
			var did: StringName = updated["def_id"]
			if did == &"house":
				house_count += 1
				prod.set_player_pop(owner_id, prod.get_pop_used(owner_id), prod.get_pop_cap(owner_id) + 5)
			elif did == &"yard":
				has_yard = true
				yard_id = int(bid)
				var yard_origin: Vector2i = updated["origin"]
				prod.register_producer(yard_id, owner_id, yard_origin, updated["size"], [&"guard", &"bow"], yard_origin + Vector2i(-2, 1))

	plan_timer_s -= dt_s
	if plan_timer_s > 0.0:
		return []
	plan_timer_s = float(PLAN_INTERVAL_S.get(difficulty, 2.0))

	return _run_plan(defs, grid, eco, cs, prod, state, enemy_hall_cell, scout_targets, threat_near_hall)


func _run_plan(
	defs: Definitions,
	grid: NavGrid,
	eco: EconomySystem,
	cs: ConstructionSystem,
	prod: ProductionSystem,
	state: MatchState,
	enemy_hall_cell: Vector2i,
	scout_targets: Array[Vector2i],
	threat_near_hall: bool
) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	var home: Vector2i = state.entities.get(hall_id, {}).get("cell", Vector2i(80,48))
	var step_cells := int(2.0 / grid.cell_size_m)

	# 1. Threat defense near hall
	if threat_near_hall:
		actions.append({"action": &"defend_hall", "time_s": elapsed_s})
		return actions

	# 2. Housing reserve if free pop <= 2
	var free_pop := prod.get_pop_cap(owner_id) - (prod.get_pop_used(owner_id) + prod.get_pop_reserved(owner_id))
	if free_pop <= 2 and prod.get_pop_cap(owner_id) < ProductionSystem.MAX_POP_CAP and not _has_unfinished(cs, &"house"):
		var house_def := defs.get_building(&"house")
		var site := _find_build_site(grid, home + Vector2i(3, -5) * step_cells, house_def.footprint)
		if site.x >= 0:
			var bid := _next_bldg_id
			_next_bldg_id += 1
			var res := cs.place_foundation(bid, owner_id, house_def, site, 0, grid, eco, true)
			if bool(res["placed"]):
				_house_sites_used += 1
				actions.append({"action": &"build_house", "building_id": bid, "cell": site})
			else:
				rejected_actions.append({"action": &"build_house", "reason": res["reason"], "time_s": elapsed_s})

	# 3. Ensure workers gather & train up to 12 workers early
	var living_workers := _count_entities(state, &"worker")
	if living_workers < 12 and prod.producers.has(hall_id):
		var hq: Array = prod.producers[hall_id]["queue"]
		if hq.size() < 2:
			var w_res := prod.enqueue_unit(hall_id, owner_id, defs.get_unit(&"worker"), eco)
			if bool(w_res["accepted"]):
				actions.append({"action": &"train_worker"})
			else:
				rejected_actions.append({"action": &"train_worker", "reason": w_res["reason"], "time_s": elapsed_s})

	# 4. Build yard if not yet built or under construction
	if not has_yard and not _has_unfinished(cs, &"yard"):
		var yard_def := defs.get_building(&"yard")
		var site := _find_build_site(grid, home + Vector2i(-9, -4) * step_cells, yard_def.footprint)
		if site.x >= 0:
			var bid := _next_bldg_id
			_next_bldg_id += 1
			var res := cs.place_foundation(bid, owner_id, yard_def, site, 0, grid, eco, true)
			if bool(res["placed"]):
				actions.append({"action": &"build_yard", "building_id": bid, "cell": site})
			else:
				rejected_actions.append({"action": &"build_yard", "reason": res["reason"], "time_s": elapsed_s})

	# 4b. Train guards and bows at a 2:1 ratio from completed yard
	if has_yard and prod.producers.has(yard_id):
		var yq: Array = prod.producers[yard_id]["queue"]
		if yq.size() < ProductionSystem.MAX_QUEUE_SLOTS:
			var train_bow := (guards_trained >= 2 and bows_trained * 2 < guards_trained)
			var u_id := &"bow" if train_bow else &"guard"
			var u_res := prod.enqueue_unit(yard_id, owner_id, defs.get_unit(u_id), eco)
			if bool(u_res["accepted"]):
				if train_bow:
					bows_trained += 1
				else:
					guards_trained += 1
				actions.append({"action": &"train_military", "unit_id": u_id})
			else:
				rejected_actions.append({"action": &"train_military", "unit_id": u_id, "reason": u_res["reason"], "time_s": elapsed_s})

	# 4c. Scout both crossings using observed terrain
	if scouts_sent < scout_targets.size():
		var target := scout_targets[scouts_sent]
		var start_cell := home - Vector2i(3 * step_cells, 0)
		var path := grid.find_path(start_cell, target)
		if not path.is_empty():
			scouts_sent += 1
			actions.append({"action": &"scout_crossing", "target": target, "path_len": path.size()})

	# 5. With >= 6 fighters and reachable target, issue a raid (keeping 2 defenders home)
	var fighter_ids := _get_fighter_ids(state)
	if fighter_ids.size() >= 6 and raid_orders.is_empty():
		var raid_squad: Array[int] = fighter_ids.slice(2) # keep 2 defenders home
		var raid_start := grid.world_to_cell(state.entities[raid_squad[0]]["position"])
		var path := grid.find_path(raid_start, enemy_hall_cell)
		if not path.is_empty():
			var order := {
				"action": &"raid",
				"time_s": elapsed_s,
				"squad_size": raid_squad.size(),
				"defenders_kept": 2,
				"target_cell": enemy_hall_cell,
				"path_len": path.size(),
				"reachable": true,
			}
			raid_orders.append(order)
			actions.append(order)
		else:
			rejected_actions.append({"action": &"raid", "reason": "unreachable_target", "time_s": elapsed_s})

	return actions


func _has_unfinished(cs: ConstructionSystem, def_id: StringName) -> bool:
	for bid in cs.foundations.keys():
		var f: Dictionary = cs.foundations[bid]
		if int(f["owner_id"]) == owner_id and f["def_id"] == def_id and not bool(f["finished"]):
			return true
	return false


func _count_entities(state: MatchState, def_id: StringName) -> int:
	var count := 0
	for eid in state.entities.keys():
		var rec: Dictionary = state.entities[eid]
		if int(rec.get("owner_id", -1)) == owner_id and rec.get("def_id", &"") == def_id:
			count += 1
	return count


func _get_fighter_ids(state: MatchState) -> Array[int]:
	var ids: Array[int] = []
	for eid in state.entities.keys():
		var rec: Dictionary = state.entities[eid]
		if int(rec.get("owner_id", -1)) != owner_id:
			continue
		var did: StringName = rec.get("def_id", &"")
		if did == &"guard" or did == &"bow" or did == &"rider":
			ids.append(int(eid))
	ids.sort()
	return ids


static func _find_build_site(grid: NavGrid, anchor: Vector2i, size: Vector2i) -> Vector2i:
	for radius in range(0, 14):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if abs(dx) != radius and abs(dy) != radius:
					continue
				var c := Vector2i(anchor.x + dx, anchor.y + dy)
				if grid.can_reserve_footprint(c, size, true):
					return c
	return Vector2i(-1, -1)
