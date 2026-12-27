extends SceneTree

## QA-09: Opponent AI verification (P09-T001 & P09-T002)
## Pass condition: Standard AI trains troops and issues a reachable raid by 12 min on seed 41.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var defs := Definitions.new()
	defs.load_defaults(TwinFordsGenerator.CELL_M)

	var map_data := TwinFordsGenerator.generate(41)
	var grid: NavGrid = map_data["grid"]
	var east_origin: Vector2i = map_data["hall_east_origin"]
	var east_exit: Vector2i = map_data["east_exit"]
	var west_exit: Vector2i = map_data["west_exit"]
	var ford_north: Vector2i = map_data["ford_north"]
	var ford_south: Vector2i = map_data["ford_south"]

	var eco := EconomySystem.new()
	eco.init_player_stock(2, 200, 180, 50, 0)
	var hall_pos := grid.cell_to_world(east_exit)
	eco.register_depot(2, 2, hall_pos)

	# Register nearby east-bank berry/wood sources (within 6 m for quick fixture)
	eco.register_source(101, &"food", 5000, hall_pos + Vector3(-6.0, 0.0, -2.0), 4)
	eco.register_source(102, &"wood", 5000, hall_pos + Vector3(-6.0, 0.0, 2.0), 4)

	var state := MatchState.new()
	state.reset(41)
	state.register_entity(&"hall",1,{"cell":map_data.hall_west,"is_structure":true})
	state.register_entity(&"hall",2,{"cell":map_data.hall_east,"is_structure":true})
	var prod := ProductionSystem.new()
	prod.set_player_pop(2, 6, 10)
	prod.register_producer(2, 2, east_origin, TwinFordsGenerator.HALL_SIZE, [&"worker"], east_exit)

	# Spawn 6 starting workers (3 food, 2 wood, 1 builder -> assigned to wood)
	for i in range(6):
		var wid := state.register_entity(&"worker", 2, {"position": hall_pos})
		eco.register_worker(wid, 2, hall_pos, 3.0)
		eco.assign_gather(wid, 101 if i < 3 else 102)

	var cs := ConstructionSystem.new()
	var ai := GovernorAI.new()
	ai.setup(2, 2, GovernorAI.Difficulty.STANDARD)

	var scouts: Array[Vector2i] = [ford_north, ford_south]
	var dt := 0.25 # 4 steps/sec is fast and exact for 2s AI planning cadence
	var max_time_s := 720.0 # 12 minutes
	var raid_time_s := -1.0

	var steps := int(max_time_s / dt)
	for s in range(steps):
		var t := float(s + 1) * dt
		eco.step(dt)
		var spawned := prod.step(dt, grid, state)
		for ev in spawned:
			if ev["def_id"] == &"worker":
				var new_wid := int(ev["entity_id"])
				var w_pos := grid.cell_to_world(ev["cell"])
				eco.register_worker(new_wid, 2, w_pos, 3.0)
				eco.assign_gather(new_wid, 101 if (new_wid % 2 == 0) else 102)

		ai.step(dt, defs, grid, eco, cs, prod, state, west_exit, scouts, false)
		if not ai.raid_orders.is_empty():
			raid_time_s = t
			break

	_assert_true(ai.has_yard, "Standard AI must construct a yard")
	_assert_true(ai.guards_trained >= 2, "Standard AI must train guards (got %d)" % ai.guards_trained)
	_assert_true(ai.bows_trained >= 1, "Standard AI must train bows in 2:1 ratio (got %d)" % ai.bows_trained)
	_assert_true(ai.scouts_sent == 2, "Standard AI must scout both crossings (got %d)" % ai.scouts_sent)
	_assert_true(not ai.raid_orders.is_empty(), "Standard AI must issue a reachable raid by 12 min on seed 41")
	if not ai.raid_orders.is_empty():
		var raid: Dictionary = ai.raid_orders[0]
		_assert_true(bool(raid["reachable"]) and int(raid["path_len"]) > 0, "Raid path must be reachable")
		_assert_true(int(raid["squad_size"]) >= 4, "Raid must include >= 4 fighters while keeping 2 defenders")

	if _failed:
		printerr("QA-09 FAILED (time=%.1fs, yard=%s, guards=%d, bows=%d, houses=%d, stock=%s)" % [
			ai.elapsed_s, str(ai.has_yard), ai.guards_trained, ai.bows_trained, ai.house_count, str(eco.stocks[2])
		])
		quit(1)
		return

	print("PASS: QA-09 governor (seed 41, raid issued at %.1fs, yard=true, guards=%d, bows=%d, scouts=%d, rejected_logs=%d)" % [
		raid_time_s, ai.guards_trained, ai.bows_trained, ai.scouts_sent, ai.rejected_actions.size()
	])
	quit(0)
