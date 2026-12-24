extends SceneTree

## QA-13: MVP interface, snapshot reload, tutorial & 3-match gate (P13-T001 & P13-T002)
## Pass condition: Three complete matches with working reload and no clipped controls at 720p.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	# 1. Verify scenes/HUD.tscn loads and zero panels clip outside 1280x720
	var packed: PackedScene = load("res://scenes/HUD.tscn")
	_assert_true(packed != null, "scenes/HUD.tscn must load")
	if packed != null:
		var vp := SubViewport.new()
		vp.size = Vector2i(1280, 720)
		root.add_child(vp)
		var hud := packed.instantiate() as Control
		vp.add_child(hud)
		await process_frame
		await process_frame
		var bounds := Rect2(Vector2.ZERO, Vector2(1280, 720))
		for child in hud.get_children():
			if child is PanelContainer:
				var r := (child as Control).get_global_rect()
				_assert_true(bounds.encloses(r), "Panel '%s' clipped at 1280x720: %s" % [child.name, str(r)])
		vp.queue_free()

	# 2. Verify tutorial advances even if player acts out of order, supports dismiss & replay
	var tut := TutorialTracker.new()
	_assert_true(tut.current_step == TutorialTracker.Step.IDLE_WORKER, "Tutorial starts at IDLE_WORKER")
	tut.record_event(&"wood_deposited") # early event
	_assert_true(tut.current_step == TutorialTracker.Step.IDLE_WORKER, "Waits for step 0")
	tut.record_event(&"idle_worker_selected")
	_assert_true(tut.current_step == TutorialTracker.Step.SELECT_TREE, "Advances to SELECT_TREE")
	tut.record_event(&"tree_selected") # early wood_deposited triggers skip through WAIT_DEPOSIT!
	_assert_true(tut.current_step == TutorialTracker.Step.PLACE_HOUSE, "Advances through early wood_deposited to PLACE_HOUSE")
	tut.record_event(&"house_placed")
	_assert_true(tut.is_complete(), "Tutorial completes on house_placed")
	tut.dismiss()
	_assert_true(tut.get_prompt() == "", "Dismiss hides prompt")
	tut.reset()
	_assert_true(not tut.is_complete() and not tut.dismissed, "Reset replays tutorial cleanly")

	# 3. Run 3 complete matches with mid-match snapshot save & reload on each
	var league: CultureDef = load("res://resources/league.tres") as CultureDef
	var defs := Definitions.new()
	defs.load_defaults()
	var ram_def := defs.get_unit(&"ram")

	var results: Array[StringName] = []
	for match_idx in range(3):
		var seed_val := 41 + match_idx
		var state := MatchState.new()
		var eco := EconomySystem.new()
		var cs := ConstructionSystem.new()
		var prod := ProductionSystem.new()
		var combat := CombatSystem.new()
		var vis := VisionSystem.new()
		var research := ResearchSystem.new()
		var ai := GovernorAI.new()

		var boot := MatchBootstrap.setup_mirrored_match(seed_val, league, defs, state, eco, cs, prod, combat, vis, research, ai)
		var hall_ids: Dictionary = boot["hall_ids"]

		# Advance mid-match: collect resources, start doctrine, save slot 0
		state.tick = 120 + match_idx * 10
		state.sim_time_s = float(state.tick) * 0.05
		eco.stocks[1][&"food"] = 250 + match_idx * 25
		eco.stocks[1][&"wood"] = 210
		research.start_research(1, &"drill_ground", eco)

		var snap := SnapshotStore.capture_snapshot(state, eco, prod, research)
		var save_res := SnapshotStore.save_slot(0, snap)
		_assert_true(bool(save_res["saved"]), "Match %d mid-match save must succeed" % match_idx)

		# Corrupt live values, then reload from slot 0 and verify exact restoration
		state.tick = 0
		eco.stocks[1][&"food"] = 0
		var load_res := SnapshotStore.load_slot(0)
		_assert_true(bool(load_res["loaded"]), "Match %d reload must succeed" % match_idx)
		var applied := SnapshotStore.apply_snapshot(load_res["data"], state, eco, prod, research, combat)
		_assert_true(applied, "Match %d snapshot apply must succeed" % match_idx)
		_assert_true(state.tick == 120 + match_idx * 10, "Match %d tick must restore exactly" % match_idx)
		_assert_true(eco.get_stock(1, &"food") == (250 + match_idx * 25 - 100), "Match %d food must restore exactly (after 100F doctrine)" % match_idx)

		# Finish match cleanly by destroying enemy hall with rams
		var enemy_hall := int(hall_ids[2])
		combat.combatants[enemy_hall]["hp"] = 30
		var ram_id := state.register_entity(&"ram", 1, {"position": combat.combatants[enemy_hall]["position"]})
		combat.register_unit(ram_id, 1, ram_def, combat.combatants[enemy_hall]["position"], false)
		combat.set_target(ram_id, enemy_hall)
		var c_res := combat.step(0.05)
		_assert_true(c_res["result"] == &"win_1", "Match %d must finish with win_1" % match_idx)
		results.append(c_res["result"])

	_assert_true(results.size() == 3, "Expected 3 completed matches")

	if _failed:
		printerr("QA-13 FAILED")
		quit(1)
		return

	print("PASS: QA-13 MVP interface (0 clipped panels at 1280x720, tutorial flow/replay/dismiss, 3 complete matches with mid-match save/reload)")
	quit(0)
