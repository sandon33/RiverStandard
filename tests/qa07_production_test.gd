extends SceneTree

## QA-07: Production escrow, queue, blocked exit, and rally verification (P07-T001 & P07-T002)
## Pass condition: Blocked exit releases exactly one paid unit when cleared.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var defs := Definitions.new()
	defs.load_defaults()
	var guard_def: UnitDef = defs.get_unit(&"guard") # 60F 20W, 24s, 1 pop

	var grid := NavGrid.new(24, 24)
	var eco := EconomySystem.new()
	eco.init_player_stock(1, 200, 180, 50, 0)
	var state := MatchState.new()
	state.reset(41)
	var prod := ProductionSystem.new()
	prod.set_player_pop(1, 6, 10)

	# Register 3x3 yard at (10,10), reserve its footprint
	grid.reserve_footprint(Vector2i(10, 10), Vector2i(3, 3), 100, true)
	prod.register_producer(100, 1, Vector2i(10, 10), Vector2i(3, 3), [&"guard", &"bow"], Vector2i(16, 11))

	# 1. Enqueue guard -> reserves 1 pop and deducts 60F / 20W
	var e1 := prod.enqueue_unit(100, 1, guard_def, eco)
	_assert_true(bool(e1["accepted"]), "First guard must enqueue")
	_assert_true(eco.get_stock(1, &"food") == 140 and eco.get_stock(1, &"wood") == 160, "Enqueue must deduct 60F 20W")
	_assert_true(prod.get_pop_reserved(1) == 1, "Enqueue must reserve 1 pop")

	# Surround entire 3x3 perimeter (every cell at dx=-1..3, dy=-1..3 outside interior)
	for dy in range(-1, 4):
		for dx in range(-1, 4):
			if dx >= 0 and dx < 3 and dy >= 0 and dy < 3:
				continue
			grid.reserve_footprint(Vector2i(10 + dx, 10 + dy), Vector2i(1, 1), 900 + dy * 10 + dx, true)

	# 2. Complete training time (24 s) while surrounded -> MUST wait, spawn 0 units, flag blocked_exit
	var spawns_blocked := prod.step(24.0, grid, state)
	_assert_true(spawns_blocked.is_empty(), "Blocked exit must spawn 0 units")
	_assert_true(bool(prod.producers[100]["blocked_exit"]), "Producer must flag blocked_exit")
	_assert_true((prod.producers[100]["queue"] as Array).size() == 1, "Paid order must stay retained in queue")

	# Wait another 5 s still blocked -> still 0 units
	var spawns_still_blocked := prod.step(5.0, grid, state)
	_assert_true(spawns_still_blocked.is_empty(), "Still-blocked exit must spawn 0 units")

	# 3. Clear exactly one exit cell (13, 11) closest to rally (16, 11) -> releases EXACTLY ONE paid unit
	grid.release_footprint(Vector2i(13, 11), Vector2i(1, 1))
	var spawns_clear := prod.step(0.05, grid, state)
	_assert_true(spawns_clear.size() == 1, "Clearing exit must release exactly 1 paid unit, got %d" % spawns_clear.size())
	_assert_true(spawns_clear[0]["cell"] == Vector2i(13, 11), "Unit must spawn at cleared exit (13,11)")
	_assert_true(spawns_clear[0]["rally_cell"] == Vector2i(16, 11), "Spawned unit must carry rally_cell (16,11)")
	_assert_true(not bool(prod.producers[100]["blocked_exit"]), "blocked_exit must clear after spawn")
	_assert_true(prod.get_pop_reserved(1) == 0 and prod.get_pop_used(1) == 7, "Pop must move from reserved to used (7)")

	# Next tick must NOT spawn a duplicate
	var spawns_after := prod.step(1.0, grid, state)
	_assert_true(spawns_after.is_empty(), "Empty queue must not spawn duplicate units")

	# 4. Verify unstarted cancel returns full refund and releases pop
	var e2 := prod.enqueue_unit(100, 1, guard_def, eco)
	_assert_true(bool(e2["accepted"]), "Second guard must enqueue")
	var food_before_cancel := eco.get_stock(1, &"food")
	var c_res := prod.cancel_slot(100, 0, eco)
	_assert_true(bool(c_res["cancelled"]), "Cancel unstarted slot must succeed")
	_assert_true(eco.get_stock(1, &"food") == food_before_cancel + 60, "Unstarted cancel must refund full 60F")
	_assert_true(prod.get_pop_reserved(1) == 0, "Cancel must release reserved pop")

	# 5. Verify destruction releases reserved pop and gives 0 refund
	prod.enqueue_unit(100, 1, guard_def, eco)
	var food_before_destroy := eco.get_stock(1, &"food")
	prod.destroy_producer(100)
	_assert_true(prod.get_pop_reserved(1) == 0, "Destruction must release reserved pop")
	_assert_true(eco.get_stock(1, &"food") == food_before_destroy, "Destruction must refund nothing")

	if _failed:
		printerr("QA-07 FAILED")
		quit(1)
		return

	print("PASS: QA-07 production (escrow pop/cost, blocked exit retained paid order & released exactly 1 unit when cleared, cancel refund, destroy loses cost)")
	quit(0)
