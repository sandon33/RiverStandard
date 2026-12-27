extends SceneTree

## QA-03: Grid & Twin Fords verification (P03-T001 & P03-T002)
## Pass condition: Both spawns reach both fords on 100 seeds (0..99).

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	# 1. Test water blocking, atomic reservations, and passability revision
	var g := NavGrid.new(32, 32)
	var rev0 := g.passability_revision
	g.set_cell_type(Vector2i(10, 10), NavGrid.CellType.WATER)
	_assert_true(not g.is_walkable(Vector2i(10, 10)), "Water cell must not be walkable")
	_assert_true(g.passability_revision > rev0, "Cell type change must bump passability_revision")

	# Partial overlap with water must fail atomically with zero reserved cells
	var r_fail := g.reserve_footprint(Vector2i(9, 9), Vector2i(2, 2), 100, true)
	_assert_true(not r_fail, "Footprint overlapping water must fail")
	_assert_true(g.reserved_cell_count() == 0, "Failed reservation must commit zero cells")

	# Legal footprint commits all 9 cells atomically
	var r_ok := g.reserve_footprint(Vector2i(2, 2), Vector2i(3, 3), 101, true)
	_assert_true(r_ok and g.reserved_cell_count() == 9, "Valid 3x3 reservation must reserve 9 cells")
	var released := g.release_footprint(Vector2i(2, 2), Vector2i(3, 3), 101)
	_assert_true(released == 9 and g.reserved_cell_count() == 0, "Release must free all 9 cells")

	# 2. Route around a vertical wall with no corner cutting
	var wall_grid := NavGrid.new(20, 20)
	for wy in range(4, 16):
		wall_grid.reserve_footprint(Vector2i(10, wy), Vector2i(1, 1), 500 + wy, true)
	var path := wall_grid.find_path(Vector2i(6, 10), Vector2i(14, 10))
	_assert_true(not path.is_empty(), "A* must find path around wall")
	_assert_true(path[0] == Vector2i(6, 10) and path[-1] == Vector2i(14, 10), "Path endpoints must match")
	for step in path:
		_assert_true(wall_grid.is_walkable(step), "Path must never enter blocked cell: %s" % str(step))
	# Check no diagonal corner cutting
	for i in range(path.size() - 1):
		var a := path[i]
		var b := path[i + 1]
		if a.x != b.x and a.y != b.y:
			_assert_true(wall_grid.is_walkable(Vector2i(b.x, a.y)) and wall_grid.is_walkable(Vector2i(a.x, b.y)), "Path must not cut blocked corners")

	# 3. Twin Fords generation on 100 seeds (0..99)
	var passed_seeds := 0
	var fallback_count := 0
	for s in range(100):
		var data := TwinFordsGenerator.generate(s)
		var tg: NavGrid = data["grid"]
		var w_exit: Vector2i = data["west_exit"]
		var e_exit: Vector2i = data["east_exit"]
		var fn: Vector2i = data["ford_north"]
		var fs: Vector2i = data["ford_south"]
		if bool(data["used_fallback"]):
			fallback_count += 1

		_assert_true(tg.width == 1536 and tg.height == 1536 and tg.cell_size_m == 0.5, "Expected 768 m world with half-metre cells")
		_assert_true(tg.world_to_cell(Vector3(767.99,0,767.99)) == Vector2i(1535,1535), "Last cell lost")
		var wn := tg.find_path(w_exit, fn)
		var ws := tg.find_path(w_exit, fs)
		var en := tg.find_path(e_exit, fn)
		var es := tg.find_path(e_exit, fs)
		var ok := (not wn.is_empty()) and (not ws.is_empty()) and (not en.is_empty()) and (not es.is_empty())
		if not ok:
			_assert_true(false, "Seed %d failed ford reachability" % s)
		else:
			passed_seeds += 1

		# Spot-check river blocking on seed 41
		if s == 41:
			_assert_true(tg.get_cell_type(tg.world_to_cell(Vector3(WorldMacroAdapter.river_center_x(10.5),0,10.5))) == NavGrid.CellType.WATER, "River must block non-ford rows")
			_assert_true(tg.get_cell_type(tg.world_to_cell(Vector3(WorldMacroAdapter.river_center_x(300.5),0,300.5))) == NavGrid.CellType.WATER, "River center must block")
			_assert_true(tg.get_cell_type(fn) == NavGrid.CellType.FORD, "North ford must be FORD")
			_assert_true(tg.get_cell_type(fs) == NavGrid.CellType.FORD, "South ford must be FORD")
			var res_list: Array = data["resources"]
			_assert_true(res_list.size() == 154, "Expected 152 mirrored resources and two fisheries, got %d" % res_list.size())
			# Verify deterministic repeat produces identical resource count & coords
			var data2 := TwinFordsGenerator.generate(41)
			_assert_true(data2["resources"].size() == res_list.size(), "Repeated seed 41 must match resource count")
			_assert_true(data2["resources"][0]["cell"] == res_list[0]["cell"], "Repeated seed 41 must be deterministic")

	_assert_true(passed_seeds == 100, "Expected 100/100 seeds reachable, got %d" % passed_seeds)

	if _failed:
		printerr("QA-03 FAILED")
		quit(1)
		return

	print("PASS: QA-03 grid (atomic reservations, wall route without corner cutting, Twin Fords %d/100 seeds reachable, fallbacks=%d)" % [passed_seeds, fallback_count])
	quit(0)
