extends SceneTree

## End-to-End Playable RTS Acceptance Suite (TEST 01 – TEST 12)
## Drives the actual configured main scene (res://scenes/Match.tscn).
## When launched WITHOUT --headless, captures real rendered PNG screenshots to docs/evidence/.

var _failed: bool = false
var _capture_shots: bool = false


func _init() -> void:
	_capture_shots = DisplayServer.get_name() != "headless"
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _save_screenshot(path: String) -> void:
	if not _capture_shots:
		return
	await process_frame
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var abs_path := ProjectSettings.globalize_path("res://docs/evidence/villager_start/" + path.get_file())
		DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
		img.save_png(abs_path)
		print("SCREENSHOT: ", abs_path, " (", img.get_width(), "x", img.get_height(), ")")


func _run_all() -> void:
	var packed: PackedScene = load("res://scenes/Match.tscn")
	_assert_true(packed != null, "scenes/Match.tscn must load")
	if packed == null:
		quit(1)
		return

	var m: MatchController = packed.instantiate() as MatchController
	root.add_child(m)
	await process_frame
	await process_frame

	var ent_view: EntityViewManager = m.get_node("Entities") as EntityViewManager
	var match_input: MatchInput = m.get_node("MatchInput") as MatchInput
	var hud_stocks: Label = m.get_node("HUD/HUDRoot/StocksPanel/StocksLabel") as Label

	# TEST 01: Populated playable world appears
	_assert_true(m.state.phase == MatchState.Phase.ACTIVE, "TEST 01: Match must be ACTIVE")
	_assert_true(m.get_node("Terrain").has_node("GeneratedTerrain"), "TEST 01: TerrainRenderer must generate world")
	_assert_true(ent_view.view_count() == 22, "TEST 01: Expected 22 starting 3D views (2 halls + 20 workers), got %d" % ent_view.view_count())
	await _save_screenshot("res://docs/evidence/phase_29/01_starting_settlement.png")

	# TEST 02: 1 starting hall and 10 villagers for local player
	var p1_halls := 0; var p1_workers := 0
	var first_worker_id := -1
	for eid in m.state.entities.keys():
		var rec: Dictionary = m.state.entities[eid]
		if int(rec["owner_id"]) == 1:
			if rec["def_id"] == &"hall": p1_halls += 1
			elif rec["def_id"] == &"worker":
				p1_workers += 1
				if first_worker_id < 0: first_worker_id = int(eid)
	_assert_true(p1_halls == 1 and p1_workers == 10, "TEST 02: Expected 1 hall & 10 workers for P1, got %d/%d" % [p1_halls, p1_workers])

	# TEST 03: Select a villager -> visible selection indicator ring appears
	match_input.selected_ids = [first_worker_id]
	match_input.selection_changed.emit(match_input.selected_ids)
	await process_frame
	_assert_true(ent_view.is_selection_ring_visible(first_worker_id), "TEST 03: Selection ring must be visible on selected villager")
	await _save_screenshot("res://docs/evidence/phase_30/02_selected_worker_ring.png")

	# TEST 04: Move order -> villager moves toward destination
	var start_pos: Vector3 = m.state.entities[first_worker_id]["position"]
	var move_target := start_pos + Vector3(8.0, 0.0, 0.0)
	match_input.dispatch_order(&"move", move_target)
	for _t in range(40): # 2.0 s
		m.step_tick()
	var moved_pos: Vector3 = m.state.entities[first_worker_id]["position"]
	_assert_true(moved_pos.distance_to(start_pos) > 1.5, "TEST 04: Villager must move on ground order (moved %.2f m)" % moved_pos.distance_to(start_pos))

	# TEST 05: Right-click tree -> villager gathers wood & increases wood stock
	var tree_id := -1
	var best_d := INF
	var w_pos: Vector3 = m.state.entities[first_worker_id]["position"]
	for sid in m.economy.sources.keys():
		var s: Dictionary = m.economy.sources[sid]
		if s["kind"] == &"wood":
			var d := w_pos.distance_to(s["position"])
			if d < best_d:
				best_d = d; tree_id = int(sid)
	var wood_before := m.economy.get_stock(1, &"wood")
	match_input.dispatch_order(&"gather", m.economy.sources[tree_id]["position"], tree_id)
	for _t in range(520): # 26 s enough to walk, chop 10 W, return & deposit
		m.step_tick()
	var wood_after := m.economy.get_stock(1, &"wood")
	_assert_true(wood_after >= wood_before + 10, "TEST 05: Wood must increase after gathering (%d -> %d)" % [wood_before, wood_after])

	# TEST 06: Construct a house -> resources deducted, foundation advances & completes
	var h_center: Vector2i = m.state.entities[m.hall_ids[1]]["cell"]
	var site := GovernorAI._find_build_site(m.grid, h_center + Vector2i(16, -8), m.definitions.get_building(&"house").footprint)
	var w_pre_build := m.economy.get_stock(1, &"wood")
	var build_res := m.issue_build(1, &"house", site)
	_assert_true(bool(build_res["placed"]), "TEST 06: House foundation must place")
	_assert_true(m.economy.get_stock(1, &"wood") == w_pre_build - 40, "TEST 06: House must deduct 40 W")
	for _t in range(420): # 21 s completes 20 s house
		m.step_tick()
	_assert_true(m.production.get_pop_cap(1) == 15, "TEST 06: Completed house must raise pop cap 10 -> 15")

	# TEST 07: Train a villager -> completes and spawns new entity view
	var pre_count := ent_view.view_count()
	var train_res := m.issue_train(1, &"worker")
	_assert_true(bool(train_res["accepted"]), "TEST 07: Train worker must enqueue")
	for _t in range(420): # 21 s completes 20 s worker
		m.step_tick()
	_assert_true(ent_view.view_count() > pre_count, "TEST 07: Trained worker must spawn new 3D view")
	await _save_screenshot("res://docs/evidence/phase_33/03_house_and_new_worker.png")

	# TEST 08: Enemy AI independently gathers/produces
	var p2_workers := 0
	for eid in m.state.entities.keys():
		if int(m.state.entities[eid]["owner_id"]) == 2 and m.state.entities[eid]["def_id"] == &"worker":
			p2_workers += 1
	_assert_true(p2_workers > 10 or m.governor.has_yard, "TEST 08: Enemy AI must independently train workers or build yard")

	# TEST 09: Combat, damage, death & view removal
	var enemy_id := -1
	for eid in m.state.entities.keys():
		if int(m.state.entities[eid]["owner_id"]) == 2 and m.state.entities[eid]["def_id"] == &"worker":
			enemy_id = int(eid); break
	var pre_ents := m.state.entities.size()
	m.combat.combatants[enemy_id]["hp"] = 1
	m.economy.workers[enemy_id]["position"] = m.state.entities[first_worker_id]["position"]
	m.economy.workers[enemy_id]["state"] = EconomySystem.WorkerState.IDLE
	m.state.entities[enemy_id]["position"] = m.state.entities[first_worker_id]["position"]
	m.combat.combatants[enemy_id]["position"] = m.state.entities[first_worker_id]["position"]
	m.combat.combatants[first_worker_id]["cooldown_s"] = 0.0
	m.combat.set_target(first_worker_id, enemy_id)
	m.step_tick()
	_assert_true(not m.state.entities.has(enemy_id), "TEST 09: Dead enemy entity must be removed")
	_assert_true(m.state.entities.size() == pre_ents - 1, "TEST 09: Entity count must decrease on death")

	# TEST 10: Save & reload preserves tick and stocks
	var snap := SnapshotStore.capture_snapshot(m.state, m.economy, m.production, m.research)
	_assert_true(bool(SaveSystem.save_atomic("e2e_test", snap)["saved"]), "TEST 10: Save must succeed")
	var loaded := SaveSystem.load_safe("e2e_test", {}, false)
	_assert_true(bool(loaded["loaded"]) and int(loaded["data"]["tick"]) == m.state.tick, "TEST 10: Reload must match saved tick")

	# TEST 11: Restart restores starting settlement with zero duplicates
	m.restart()
	_assert_true(m.state.tick == 0, "TEST 11: Restart must reset tick to 0")
	await process_frame
	_assert_true(ent_view.view_count() == 22, "TEST 11: Restart must restore exactly 22 views with zero duplicates, got %d" % ent_view.view_count())

	# TEST 12: Complete match through victory (destroy enemy hall)
	var hud_root := m.get_node("HUD/HUDRoot")
	hud_root._on_pause_pressed()
	_assert_true(m.paused and m.get_node("HUD/HUDRoot/PauseOverlay").visible, "Pause overlay must open on pause")
	await _save_screenshot("res://docs/evidence/phase_41/04_pause_menu_overlay.png")
	hud_root._on_pause_pressed()
	_assert_true(not m.paused, "Resume must unpause match")

	var eh_id := int(m.hall_ids[2])
	var attacker := -1
	for eid in m.state.entities.keys():
		if int(m.state.entities[eid]["owner_id"]) == 1 and m.state.entities[eid]["def_id"] == &"worker":
			attacker = int(eid); break
	m.combat.combatants[eh_id]["hp"] = 1
	m.combat.combatants[eh_id]["position"] = m.state.entities[attacker]["position"]
	m.combat.set_target(attacker, eh_id)
	m.step_tick()
	_assert_true(m.state.phase == MatchState.Phase.RESULT, "TEST 12: Destroying enemy hall must end match in RESULT phase")
	_assert_true(hud_stocks != null, "HUD stocks label must exist")

	m.queue_free()
	if _failed:
		printerr("E2E PLAYABLE TEST FAILED")
		quit(1)
		return

	print("PASS: E2E TEST 01–TEST 12 (live Match.tscn, 22 3D views, selection ring, move, gather+deposit, build house, train worker, AI active, combat removal, save/load, restart, victory)")
	quit(0)
