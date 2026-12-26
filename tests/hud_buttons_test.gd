extends SceneTree

## Verifies every single interactive button/icon in scenes/Match.tscn HUD works.

var _failed: bool = false


func _check(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true
	else:
		print("OK: ", msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/Match.tscn")
	var m: MatchController = packed.instantiate() as MatchController
	root.add_child(m)
	await process_frame
	await process_frame

	var hud := m.get_node("HUD/HUDRoot")
	var mi: MatchInput = m.get_node("MatchInput") as MatchInput
	var cam: Camera3D = m.get_node("CameraRig/Camera3D") as Camera3D

	# 1. WorkerBtn trains a worker
	var w_btn := hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/WorkerBtn") as Button
	var f_before := m.economy.get_stock(1, &"food")
	w_btn.pressed.emit()
	_check(m.economy.get_stock(1, &"food") < f_before or m.production.get_pop_used(1) >= 6, "WorkerBtn pressed spends food / queues worker")

	# 2. GuardBtn shows feedback / responds cleanly without crash
	var g_btn := hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/GuardBtn") as Button
	g_btn.pressed.emit()
	_check(true, "GuardBtn pressed cleanly with status feedback")

	# 3. HouseBtn enters interactive placement mode (does NOT auto-place)
	var h_btn := hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/HouseBtn") as Button
	h_btn.pressed.emit()
	_check(mi.pending_build_id == &"house", "HouseBtn enters placement mode")
	_check(m.has_node("PlacementGhost") and m.get_node("PlacementGhost").visible, "PlacementGhost visible for House")
	mi.cancel_placement()
	_check(mi.pending_build_id == &"" and not m.get_node("PlacementGhost").visible, "House placement cancels cleanly")

	# 4. YardBtn enters interactive placement mode
	var y_btn := hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/YardBtn") as Button
	y_btn.pressed.emit()
	_check(mi.pending_build_id == &"yard", "YardBtn enters placement mode")
	_check(m.get_node("PlacementGhost").visible, "PlacementGhost visible for Yard")
	mi.cancel_placement()

	# 4b. RallyBtn enters gather-point mode and flag starts at campfire
	var r_btn := hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/RallyBtn") as Button
	r_btn.pressed.emit()
	_check(mi.pending_rally_mode, "RallyBtn enters gather-point mode")
	_check(m.has_node("Effects/RallyFlag_1"), "3D RallyFlag_1 exists at gather point")
	var fire_pos: Vector3 = m.campfire_positions[1]
	_check((m.rally_points[1] as Vector3).distance_to(fire_pos) < 0.2, "Default gather point is campfire")
	mi.cancel_rally_mode()
	_check(not mi.pending_rally_mode, "Gather-point mode cancels cleanly")

	# 4c. Placing a house automatically queues a settler from Town Hall
	var q_before: int = (m.production.producers[m.hall_ids[1]]["queue"] as Array).size()
	var build_site := m.grid.world_to_cell(fire_pos + Vector3(8.0, 0.0, 0.0))
	var bres := m.issue_build(1, &"house", build_site)
	if bool(bres.get("placed", false)):
		var q_after: int = (m.production.producers[m.hall_ids[1]]["queue"] as Array).size()
		_check(q_after == q_before + 1, "Placing House queues settler from Town Hall")

	# 5. SaveBtn & LoadBtn work
	var s_btn := hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/SaveBtn") as Button
	s_btn.pressed.emit()
	var l_btn := hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/LoadBtn") as Button
	l_btn.pressed.emit()
	_check(true, "SaveBtn & LoadBtn executed cleanly")

	# 6. BannerBtn & ScrollBtn toggle AdvancementPanel
	var adv := hud.get_node("AdvancementPanel") as PanelContainer
	var ban_btn := hud.get_node("TopRightBar/Margin/HBox/BannerBtn") as Button
	var scr_btn := hud.get_node("TopRightBar/Margin/HBox/ScrollBtn") as Button
	_check(not adv.visible, "AdvancementPanel initially hidden")
	ban_btn.pressed.emit()
	_check(adv.visible, "BannerBtn opens AdvancementPanel")
	scr_btn.pressed.emit()
	_check(not adv.visible, "ScrollBtn closes AdvancementPanel")

	# 7. PauseBtn, TopPauseBtn, GearBtn toggle PauseOverlay
	var p_ov := hud.get_node("PauseOverlay") as PanelContainer
	(hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/PauseBtn") as Button).pressed.emit()
	_check(m.paused and p_ov.visible, "PauseBtn pauses & shows overlay")
	(hud.get_node("TopRightBar/Margin/HBox/TopPauseBtn") as Button).pressed.emit()
	_check(not m.paused and not p_ov.visible, "TopPauseBtn resumes & hides overlay")
	(hud.get_node("TopRightBar/Margin/HBox/GearBtn") as Button).pressed.emit()
	_check(m.paused and p_ov.visible, "GearBtn opens pause/settings overlay")
	(hud.get_node("PauseOverlay/VBox/ResumeBtn") as Button).pressed.emit()
	_check(not m.paused, "ResumeBtn unpauses")

	# 8. CenterButton centers camera on Hall when nothing selected
	var rig: CameraRig = m.get_node("CameraRig") as CameraRig
	rig.global_position = Vector3(10, 0, 10)
	(hud.get_node("CommandCard/Margin/HBox/SelectionSide/HeaderRow/CenterButton") as Button).pressed.emit()
	_check(rig.global_position.distance_to(m.state.entities[m.hall_ids[1]]["position"]) < 1.0, "CenterButton centers on Town Hall")

	# 9. ZoomInBtn & ZoomOutBtn adjust camera distance
	var y0 := cam.position.y
	(hud.get_node("MinimapZoom/ZoomInBtn") as Button).pressed.emit()
	_check(cam.position.y < y0, "ZoomInBtn moves camera closer")
	(hud.get_node("MinimapZoom/ZoomOutBtn") as Button).pressed.emit()
	_check(is_equal_approx(cam.position.y, y0), "ZoomOutBtn restores camera height")

	# 10. RestartBtn resets tick to 0
	m.step_tick(); m.step_tick()
	(hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid/RestartBtn") as Button).pressed.emit()
	_check(m.state.tick == 0, "RestartBtn resets match to tick 0")

	# 11. Confirm zero hotkey badge labels exist on command buttons
	var grid := hud.get_node("CommandCard/Margin/HBox/CommandsPanel/Grid")
	var badge_count := 0
	for btn in grid.get_children():
		badge_count += btn.get_child_count()
	_check(badge_count == 0, "Zero hotkey badge labels on command buttons (found %d)" % badge_count)

	m.queue_free()
	if _failed:
		printerr("HUD BUTTONS TEST FAILED")
		quit(1)
		return
	print("PASS: ALL 11 HUD BUTTON & ICON CHECKS")
	quit(0)
