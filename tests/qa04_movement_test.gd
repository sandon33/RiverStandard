extends SceneTree

## QA-04: Movement & ford crossing verification (P04-T001 & P04-T002)
## Pass condition: 12 units cross within 90 s with zero blocked-cell entries,
## compress through ford, and restore line on exit. Tested on BOTH fords (R03).

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var map_data := TwinFordsGenerator.generate(41)
	var grid: NavGrid = map_data["grid"]

	# Preserve a 60 metre crossing test around the actual generated river.
	var north: Vector2i = map_data.ford_north
	var south: Vector2i = map_data.ford_south
	var approach := Vector2i(60,0)
	var res_north := _run_crossing_case(grid, north - approach, north + approach, "north_ford")
	var res_south := _run_crossing_case(grid, south - approach, south + approach, "south_ford")

	# Verify repeated deterministic slot allocation (no duplicate cells)
	var unit_ids: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
	var slots_a := MovementSystem.allocate_formation_slots(unit_ids, north + approach, Vector2(1, 0), MovementSystem.Formation.LINE, grid)
	var slots_b := MovementSystem.allocate_formation_slots(unit_ids, north + approach, Vector2(1, 0), MovementSystem.Formation.LINE, grid)
	var unique_cells: Dictionary = {}
	for uid in unit_ids:
		_assert_true(slots_a[uid] == slots_b[uid], "Slot allocation must be deterministic for unit %d" % uid)
		unique_cells[slots_a[uid]] = true
	_assert_true(unique_cells.size() == 12, "All 12 formation slots must be unique cells, got %d" % unique_cells.size())

	if _failed:
		printerr("QA-04 FAILED")
		quit(1)
		return

	print("PASS: QA-04 movement (north=%.1fs south=%.1fs, 12 units crossed, compressed & restored line, blocked_entries=0)" % [float(res_north["time_s"]), float(res_south["time_s"])])
	quit(0)


func _run_crossing_case(grid: NavGrid, start_center: Vector2i, goal_center: Vector2i, label: String) -> Dictionary:
	var mover := MovementSystem.new()
	var entities: Dictionary = {}
	var unit_ids: Array[int] = []

	var start_slots := MovementSystem.allocate_formation_slots(
		[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
		start_center,
		Vector2(1.0, 0.0),
		MovementSystem.Formation.LINE,
		grid
	)
	for uid in range(1, 13):
		var c: Vector2i = start_slots[uid]
		entities[uid] = {
			"id": uid,
			"owner_id": 1,
			"position": grid.cell_to_world(c),
			"speed_mps": 3.0,
		}
		unit_ids.append(uid)

	var order := mover.issue_group_move(1, unit_ids, goal_center, MovementSystem.Formation.LINE, grid, entities, 3.0)
	_assert_true(bool(order["accepted"]), "[%s] group move must be accepted" % label)

	var dt := 0.05
	var max_ticks := 1800 # 90.0 simulated seconds
	var arrived_tick := -1

	for tick in range(1, max_ticks + 1):
		var step_res := mover.step(dt, grid, entities)
		if int(step_res["arrived_units"]) == 12:
			arrived_tick = tick
			break

	var grp := mover.get_group_state(1)
	var time_s := float(arrived_tick) * dt if arrived_tick > 0 else 999.0

	_assert_true(time_s >= 19.9, "Fine cells must not accelerate a 60 m crossing at 3 m/s")
	_assert_true(arrived_tick > 0, "[%s] all 12 units must cross within 90 s" % label)
	_assert_true(mover.blocked_cell_entries == 0, "[%s] expected 0 blocked cell entries, got %d" % [label, mover.blocked_cell_entries])
	_assert_true(bool(grp.get("compressed_ever", false)), "[%s] squad must compress to COLUMN inside ford" % label)
	_assert_true(bool(grp.get("restored_after_choke", false)), "[%s] squad must restore LINE after exiting ford" % label)
	_assert_true(int(grp.get("active_formation", -1)) == MovementSystem.Formation.LINE, "[%s] final active formation must be LINE" % label)

	# Verify final line frontage (spread in Z > spread in X for eastbound move)
	var min_x := INF; var max_x := -INF
	var min_z := INF; var max_z := -INF
	for uid in unit_ids:
		var p: Vector3 = entities[uid]["position"]
		min_x = minf(min_x, p.x); max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z); max_z = maxf(max_z, p.z)
	_assert_true((max_z - min_z) > (max_x - min_x), "[%s] restored LINE must have wider frontage along Z than X" % label)

	return {"time_s": time_s, "blocked": mover.blocked_cell_entries}
