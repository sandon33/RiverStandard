extends SceneTree

## QA-01: Foundation verification (P01-T001 & P01-T002)
## Pass condition: 600 ticks take 30 simulated seconds and restart clears IDs.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var packed: PackedScene = load("res://scenes/Match.tscn")
	_assert_true(packed != null, "scenes/Match.tscn must load")
	if packed == null:
		quit(1)
		return

	var match_node := packed.instantiate()
	root.add_child(match_node)

	# 1. Verify required scene tree ownership (docs/architecture.md)
	_assert_true(match_node.name == "Match", "Root node must be named Match")
	for child_name in ["Terrain", "Entities", "CameraRig", "Effects", "HUD"]:
		_assert_true(match_node.has_node(child_name), "Missing child node: %s" % child_name)
	_assert_true(match_node.get_node("HUD") is CanvasLayer, "HUD must be a CanvasLayer")

	# 2. Verify immutable definitions and duplicate-free repeated load
	var defs = match_node.definitions
	defs.load_defaults()
	var unit_count_1: int = defs.get_unit_ids().size()
	var bldg_count_1: int = defs.get_building_ids().size()
	defs.load_defaults()
	var unit_count_2: int = defs.get_unit_ids().size()
	var bldg_count_2: int = defs.get_building_ids().size()
	_assert_true(unit_count_1 == 5 and unit_count_2 == 5, "Expected 5 unit defs, got %d/%d" % [unit_count_1, unit_count_2])
	_assert_true(bldg_count_1 == 8 and bldg_count_2 == 8, "Expected 8 building defs, got %d/%d" % [bldg_count_1, bldg_count_2])
	_assert_true(defs.is_locked(), "Definitions must be locked after load_defaults()")
	_assert_true(defs.validate().is_empty(), "Definitions validation must pass: %s" % str(defs.validate()))

	var worker = defs.get_unit(&"worker")
	_assert_true(worker != null and worker.hp == 40 and is_equal_approx(worker.speed_mps, 2.2) and int(worker.cost["food"]) == 50, "Worker def must match balancing.md")
	_assert_true(worker.cost.is_read_only(), "Worker cost dictionary must be read-only")
	var hall = defs.get_building(&"hall")
	_assert_true(hall != null and hall.footprint == Vector2i(4, 4) and hall.hp == 1200 and hall.pop_provided == 10, "Hall def must match balancing.md")

	# 3. Verify 600 fixed ticks take exactly 30 simulated seconds (50 ms step)
	match_node.start_match(41)
	var base_count: int = match_node.state.entities.size()
	var base_next_id: int = match_node.state.next_entity_id
	_assert_true(base_count == 22, "Expected 22 starting entities (2 halls + 20 workers), got %d" % base_count)
	var ticks_ran: int = match_node.advance_time(30.0)
	_assert_true(ticks_ran == 600, "Expected 600 ticks in 30.0 s, got %d" % ticks_ran)
	_assert_true(match_node.state.tick == 600, "Expected state.tick == 600, got %d" % match_node.state.tick)
	_assert_true(abs(match_node.state.sim_time_s - 30.0) < 0.0001, "Expected sim_time_s == 30.0, got %f" % match_node.state.sim_time_s)

	# Pause must stop simulation ticks
	match_node.paused = true
	var paused_ticks: int = match_node.advance_time(5.0)
	_assert_true(paused_ticks == 0 and match_node.state.tick == 600, "Paused match must not advance ticks")
	match_node.paused = false

	# 4. Verify entity ID allocation and restart restores exact starting settlement (22 entities: 2 halls + 20 workers)
	var pre_add_count: int = match_node.state.entities.size()
	var pre_add_next: int = match_node.state.next_entity_id
	var id1: int = match_node.state.register_entity(&"worker", 1)
	var id2: int = match_node.state.register_entity(&"guard", 2)
	_assert_true(id1 == pre_add_next and id2 == pre_add_next + 1, "Expected sequential IDs %d and %d, got %d and %d" % [pre_add_next, pre_add_next + 1, id1, id2])
	_assert_true(match_node.state.entities.size() == pre_add_count + 2, "Expected 2 added entities before restart")

	match_node.restart()
	_assert_true(match_node.state.seed == 41, "Restart must preserve seed 41")
	_assert_true(match_node.state.tick == 0, "Restart must reset tick to 0")
	_assert_true(match_node.state.sim_time_s == 0.0, "Restart must reset sim_time_s to 0.0")
	_assert_true(match_node.state.next_entity_id == base_next_id, "Restart must reset next_entity_id to %d" % base_next_id)
	_assert_true(match_node.state.entities.size() == base_count, "Restart must restore exact %d starting entities" % base_count)
	var id_after: int = match_node.state.register_entity(&"worker", 1)
	_assert_true(id_after == base_next_id, "First ID after restart must be %d, got %d" % [base_next_id, id_after])

	match_node.queue_free()
	if _failed:
		printerr("QA-01 FAILED")
		quit(1)
		return

	print("PASS: QA-01 foundation (Match scene, 5 units / 8 buildings immutable, 600 ticks = 30.0 s, restart clears IDs)")
	quit(0)
