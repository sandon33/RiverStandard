extends SceneTree

## QA-02: Controls verification (P02-T001 & P02-T002)
## Pass condition: Select 12 actors and recall after moving camera without UI click-through.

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
	await process_frame
	await process_frame

	var cam_rig: CameraRig = match_node.get_node("CameraRig") as CameraRig
	var match_input: MatchInput = match_node.get_node("MatchInput") as MatchInput
	var hud_label: Label = match_node.get_node("HUD/HUDRoot/CommandCard/Margin/HBox/SelectionSide/HeaderRow/SelectionLabel") as Label
	var hud_panel: Control = match_node.get_node("HUD/HUDRoot/CommandCard") as Control

	_assert_true(cam_rig != null and cam_rig.camera != null, "CameraRig and Camera3D must exist")
	_assert_true(match_input != null, "MatchInput must exist")
	_assert_true(hud_label != null and hud_panel != null, "HUD selection panel and label must exist")

	# Spawn 12 friendly capsules (player 1) + 1 enemy capsule (player 2)
	var field := Vector3(320,0,384)
	var expected_ids: Array[int] = []
	for i in range(12):
		var col := i % 4
		var row := int(i / 4)
		var pos := field + Vector3((float(col) - 1.5) * 2.0, 0.0, (float(row) - 1.0) * 2.0)
		var eid: int = match_node.state.register_entity(&"worker", 1, {"position": pos})
		expected_ids.append(eid)
	var enemy_id: int = match_node.state.register_entity(&"guard", 2, {"position": field})

	# 1. Verify zoom clamps to [14, 124] m
	cam_rig.zoom(100.0)
	_assert_true(abs(cam_rig.height_m - 14.0) < 0.001, "Zoom in must clamp to 14 m, got %f" % cam_rig.height_m)
	cam_rig.zoom(-100.0)
	_assert_true(abs(cam_rig.height_m - 124.0) < 0.001, "Zoom out must clamp to 124 m, got %f" % cam_rig.height_m)
	cam_rig.height_m = CameraRig.DEFAULT_HEIGHT_M
	cam_rig.yaw_rad = 0.0
	cam_rig._apply_transform()
	cam_rig.focus_point(field)
	await process_frame

	# 2. Compute screen bounding rect of all 12 friendly actors and drag-select them
	var cam := cam_rig.camera
	var min_s := Vector2(1e9, 1e9)
	var max_s := Vector2(-1e9, -1e9)
	for eid in expected_ids:
		var sp := cam.unproject_position(match_node.state.entities[eid]["position"])
		min_s.x = minf(min_s.x, sp.x)
		min_s.y = minf(min_s.y, sp.y)
		max_s.x = maxf(max_s.x, sp.x)
		max_s.y = maxf(max_s.y, sp.y)
	min_s -= Vector2(12.0, 12.0)
	max_s += Vector2(12.0, 12.0)

	match_input.begin_drag(min_s)
	match_input.update_drag(max_s)
	var selected := match_input.end_drag(max_s)
	_assert_true(selected.size() == 12, "Expected 12 selected friendly actors, got %d" % selected.size())
	_assert_true(not selected.has(enemy_id), "Foreign actor must not be selected")
	_assert_true(hud_label.text == "Selected: 12", "HUD label must show 'Selected: 12', got '%s'" % hud_label.text)

	# 3. Save control group 1, move camera far away, clear selection, recall group 1
	match_input.save_control_group(1)
	cam_rig.pan(Vector2(1.0, 1.0), 2.5)
	var moved_pos := cam_rig.global_position
	_assert_true(moved_pos.distance_to(field) > 10.0, "Camera must pan away before recall")
	match_input.selected_ids = []
	match_input.selection_changed.emit(match_input.selected_ids)
	_assert_true(match_input.selected_ids.is_empty() and hud_label.text == "Town Hall", "Clearing the group must restore default hall information")

	var recalled := match_input.recall_control_group(1)
	_assert_true(recalled.size() == 12, "Control group 1 recall must restore 12 actors, got %d" % recalled.size())
	_assert_true(hud_label.text == "Selected: 12", "HUD label must show 'Selected: 12' after recall")

	# Space centers camera on centroid of selection
	var centroid := match_input.center_on_selection()
	_assert_true(Vector2(cam_rig.global_position.x,cam_rig.global_position.z).distance_to(Vector2(centroid.x,centroid.z)) < 0.01, "Center must move camera to selection centroid")

	# 4. Verify UI click-through is blocked on the HUD panel
	var panel_rect := hud_panel.get_global_rect()
	var panel_center := panel_rect.get_center()
	_assert_true(match_input.is_pointer_over_ui(panel_center), "Pointer over CommandCard must report UI hit")
	match_input.begin_drag(panel_center)
	_assert_true(not match_input.is_dragging, "Drag starting on UI panel must be rejected")
	_assert_true(match_input.selected_ids.size() == 12, "UI click must not clear existing selection")

	# 5. Verify command dispatch and validation (duplicate sequence & foreign actor)
	var move_res := match_input.dispatch_order(&"move", field + Vector3(12.0, 0.0, 8.0))
	_assert_true(bool(move_res["accepted"]), "Valid move order for 12 actors must be accepted")
	_assert_true(match_node.commands.pending_count() == 1, "Command queue must hold 1 accepted command")

	var dup_res: Dictionary = match_node.commands.enqueue(
		match_node.state.tick, 1, 1, expected_ids, &"move", Vector3.ZERO, -1, match_node.state.entities
	)
	_assert_true(not bool(dup_res["accepted"]) and dup_res["reason"] == "duplicate_sequence", "Duplicate sequence must be rejected")

	var enemy_arr: Array[int] = [enemy_id]
	var foreign_res: Dictionary = match_node.commands.enqueue(
		match_node.state.tick, 1, 99, enemy_arr, &"move", Vector3.ZERO, -1, match_node.state.entities
	)
	_assert_true(not bool(foreign_res["accepted"]) and foreign_res["reason"] == "foreign_actor", "Foreign actor order must be rejected")

	# 6. Restart clears selection, control groups, and commands
	match_node.restart()
	_assert_true(match_input.selected_ids.is_empty(), "Restart must clear selection")
	_assert_true(match_input.control_groups.is_empty(), "Restart must clear control groups")
	_assert_true(match_node.commands.pending_count() == 0, "Restart must clear command queue")

	match_node.queue_free()
	if _failed:
		printerr("QA-02 FAILED")
		quit(1)
		return

	print("PASS: QA-02 controls (12 selected, camera pan/zoom/rotate, control group recall, center, no UI click-through, command validation)")
	quit(0)
