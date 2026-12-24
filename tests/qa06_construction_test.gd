extends SceneTree

## QA-06: Construction & staged foundation verification (P06-T001 & P06-T002)
## Pass condition: Quarter-built yard returns 75 wood and frees every cell.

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
	var yard_def: BuildingDef = defs.get_building(&"yard")
	_assert_true(yard_def != null, "yard BuildingDef must exist")

	var grid := NavGrid.new(32, 32)
	grid.set_cell_type(Vector2i(10, 10), NavGrid.CellType.WATER)
	var eco := EconomySystem.new()
	eco.init_player_stock(1, 200, 180, 50, 0)
	var cs := ConstructionSystem.new()

	# 1. Footprint preview validation checks
	var v_water := cs.validate_placement(1, yard_def, Vector2i(9, 9), 0, grid, eco)
	_assert_true(not bool(v_water["valid"]) and v_water["reason"] == "not_dry_land", "Water overlap must be rejected")

	var v_oob := cs.validate_placement(1, yard_def, Vector2i(31, 31), 0, grid, eco)
	_assert_true(not bool(v_oob["valid"]) and v_oob["reason"] == "out_of_bounds", "Out of bounds must be rejected")

	var v_vis := cs.validate_placement(1, yard_def, Vector2i(4, 4), 0, grid, eco, false)
	_assert_true(not bool(v_vis["valid"]) and v_vis["reason"] == "not_visible", "Non-visible cell must be rejected")

	# Quarter-turn rotation swaps non-square footprints
	var rect_sz := ConstructionSystem.rotated_size(Vector2i(3, 2), 1)
	_assert_true(rect_sz == Vector2i(2, 3), "Quarter turn must rotate (3,2) -> (2,3)")

	# 2. Place yard (3x3, 100 W, 40 s) atomically
	var place := cs.place_foundation(50, 1, yard_def, Vector2i(4, 4), 0, grid, eco)
	_assert_true(bool(place["placed"]), "Valid yard placement must succeed")
	_assert_true(grid.reserved_cell_count() == 9, "Yard must reserve 9 cells")
	_assert_true(eco.get_stock(1, &"wood") == 80, "Yard placement must spend 100 W leaving 80 W, got %d" % eco.get_stock(1, &"wood"))

	# Placing overlapping foundation must fail atomically
	var overlap := cs.place_foundation(51, 1, yard_def, Vector2i(5, 5), 0, grid, eco)
	_assert_true(not bool(overlap["placed"]) and overlap["reason"] == "footprint_blocked", "Overlapping yard must fail")

	# 3. Build yard to 25% (10 s at 1 worker) and cancel -> must return 75 wood and free all 9 cells
	var f25 := cs.advance_build(50, 10.0, 1)
	_assert_true(abs(float(f25["progress"]) - 0.25) < 0.001, "Expected 25%% progress, got %f" % float(f25["progress"]))
	_assert_true(int(f25["stage"]) == ConstructionSystem.Stage.STAKES, "25%% must be STAKES stage")

	var cancel_res := cs.cancel_foundation(50, grid, eco)
	_assert_true(bool(cancel_res["cancelled"]), "Cancel must succeed")
	_assert_true(int(cancel_res["refund"].get(&"wood", 0)) == 75, "Quarter-built yard cancel must return 75 wood, got %s" % str(cancel_res["refund"]))
	_assert_true(eco.get_stock(1, &"wood") == 155, "Wood stock must return to 155 (80 + 75), got %d" % eco.get_stock(1, &"wood"))
	_assert_true(int(cancel_res["freed_cells"]) == 9 and grid.reserved_cell_count() == 0, "Cancel must free all 9 cells")

	# 4. Build second yard with 2 workers (1.5x speed): 10 s -> 37.5% -> FRAME stage; finish -> FINISHED
	var place2 := cs.place_foundation(52, 1, yard_def, Vector2i(14, 14), 0, grid, eco)
	_assert_true(bool(place2["placed"]), "Second yard must place")
	var f_frame := cs.advance_build(52, 10.0, 2)
	_assert_true(int(f_frame["stage"]) == ConstructionSystem.Stage.FRAME, "37.5%% must enter FRAME stage")
	var f_done := cs.advance_build(52, 30.0, 2)
	_assert_true(bool(f_done["finished"]) and int(f_done["stage"]) == ConstructionSystem.Stage.FINISHED, "Yard must finish at 100%%")

	# Enemy destruction refunds nothing and frees all 9 cells
	var wood_before_destroy := eco.get_stock(1, &"wood")
	var freed_destroy := cs.destroy_foundation(52, grid)
	_assert_true(freed_destroy == 9 and grid.reserved_cell_count() == 0, "Destruction must free all 9 cells")
	_assert_true(eco.get_stock(1, &"wood") == wood_before_destroy, "Destruction must refund nothing")

	# 5. Verify Foundation.tscn stages toggle cleanly
	var packed: PackedScene = load("res://scenes/Foundation.tscn")
	_assert_true(packed != null, "scenes/Foundation.tscn must load")
	if packed != null:
		var fv: FoundationView = packed.instantiate() as FoundationView
		root.add_child(fv)
		await process_frame
		fv.set_stage(ConstructionSystem.Stage.STAKES)
		_assert_true(fv.stakes_node.visible and not fv.frame_node.visible and not fv.finished_node.visible, "STAKES stage visibility mismatch")
		fv.set_stage(ConstructionSystem.Stage.FRAME)
		_assert_true(not fv.stakes_node.visible and fv.frame_node.visible and not fv.finished_node.visible, "FRAME stage visibility mismatch")
		fv.set_stage(ConstructionSystem.Stage.FINISHED)
		_assert_true(not fv.stakes_node.visible and not fv.frame_node.visible and fv.finished_node.visible, "FINISHED stage visibility mismatch")
		fv.queue_free()

	if _failed:
		printerr("QA-06 FAILED")
		quit(1)
		return

	print("PASS: QA-06 construction (preview validation, quarter-built yard refunded 75 wood & freed 9 cells, 0/33/100 stages, destroy 0 refund)")
	quit(0)
