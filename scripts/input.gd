class_name MatchInput
extends Node

## Player input handler: WASD pan, Q/E rotate, wheel zoom, Space center,
## drag-box selection, Ctrl+1..9 control groups, and order dispatch.
## Consumes UI bounds before touching world selection (no click-through).

signal selection_changed(selected_ids: Array[int])
signal order_dispatched(result: Dictionary)
signal drag_rect_changed(rect: Rect2, active: bool)
signal status_message(text: String)

const DRAG_THRESHOLD_PX: float = 6.0

@export var local_player_id: int = 1
@export var match_path: NodePath = NodePath("..")
@export var camera_rig_path: NodePath = NodePath("../CameraRig")
@export var hud_root_path: NodePath = NodePath("../HUD/HUDRoot")

var selected_ids: Array[int] = []
var control_groups: Dictionary = {} # int (1..9) -> Array[int]
var is_dragging: bool = false
var drag_start_px: Vector2 = Vector2.ZERO
var drag_current_px: Vector2 = Vector2.ZERO
var pending_order_mode: StringName = &""
var pending_build_id: StringName = &""
var pending_rally_mode: bool = false

var _placement_ghost: MeshInstance3D
var _placement_mat_ok: StandardMaterial3D
var _placement_mat_bad: StandardMaterial3D
var _placement_cell: Vector2i = Vector2i(-1, -1)

var _match: MatchController
var _camera_rig: CameraRig
var _hud_root: Control
var _next_sequence: int = 1


func _ready() -> void:
	_match = get_node_or_null(match_path) as MatchController
	_camera_rig = get_node_or_null(camera_rig_path) as CameraRig
	_hud_root = get_node_or_null(hud_root_path) as Control
	if _match != null:
		_match.match_restarted.connect(_on_match_restarted)
	_init_placement_ghost()


func _process(delta: float) -> void:
	if _camera_rig == null:
		return
	var pan_vec := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		pan_vec.y += 1.0
	if Input.is_key_pressed(KEY_S):
		pan_vec.y -= 1.0
	if Input.is_key_pressed(KEY_D):
		pan_vec.x += 1.0
	if Input.is_key_pressed(KEY_A) and pending_order_mode == &"":
		pan_vec.x -= 1.0
	if pan_vec != Vector2.ZERO:
		_camera_rig.pan(pan_vec, delta)

	var rot_dir := 0.0
	if Input.is_key_pressed(KEY_Q):
		rot_dir += 1.0
	if Input.is_key_pressed(KEY_E):
		rot_dir -= 1.0
	if rot_dir != 0.0:
		_camera_rig.rotate_yaw(rot_dir, delta)

	if pending_build_id != &"":
		_update_placement_ghost()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if _camera_rig != null and not is_pointer_over_ui(mb.position):
				_camera_rig.zoom(1.0)
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if _camera_rig != null and not is_pointer_over_ui(mb.position):
				_camera_rig.zoom(-1.0)
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if is_pointer_over_ui(mb.position):
					return
				if pending_build_id != &"":
					_try_confirm_placement()
					get_viewport().set_input_as_handled()
					return
				if pending_rally_mode:
					_set_rally_at_screen(mb.position)
					cancel_rally_mode()
					get_viewport().set_input_as_handled()
					return
				if pending_order_mode != &"":
					_dispatch_ground_order(mb.position, pending_order_mode)
					pending_order_mode = &""
					get_viewport().set_input_as_handled()
					return
				begin_drag(mb.position)
				get_viewport().set_input_as_handled()
			elif is_dragging:
				end_drag(mb.position)
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if is_pointer_over_ui(mb.position):
				return
			if pending_build_id != &"":
				cancel_placement()
				status_message.emit("Placement cancelled.")
				get_viewport().set_input_as_handled()
				return
			if pending_rally_mode:
				cancel_rally_mode()
				status_message.emit("Gather point cancelled.")
				get_viewport().set_input_as_handled()
				return
			# Classic AoE: right-click ground while only Town Hall is selected sets gather point
			if _is_only_hall_selected():
				_set_rally_at_screen(mb.position)
				get_viewport().set_input_as_handled()
				return
			_dispatch_ground_order(mb.position, &"move")
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and is_dragging:
		update_drag((event as InputEventMouseMotion).position)
	elif event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_SPACE:
			center_on_selection()
		elif ke.keycode == KEY_H:
			dispatch_order(&"hold", Vector3.ZERO)
		elif ke.keycode == KEY_X:
			dispatch_order(&"stop", Vector3.ZERO)
		elif ke.keycode == KEY_ESCAPE:
			pending_order_mode = &""
			cancel_placement()
			cancel_rally_mode()
			if is_dragging:
				is_dragging = false
				drag_rect_changed.emit(Rect2(), false)
		elif ke.keycode >= KEY_1 and ke.keycode <= KEY_9:
			var group_idx := int(ke.keycode - KEY_1) + 1
			if ke.ctrl_pressed:
				save_control_group(group_idx)
			else:
				recall_control_group(group_idx)


func is_pointer_over_ui(screen_pos: Vector2) -> bool:
	if _hud_root != null and _hud_root.visible:
		if _contains_blocking_control(_hud_root, screen_pos):
			return true
	var vp := get_viewport()
	if vp != null:
		var hovered := vp.gui_get_hovered_control()
		if hovered != null and hovered.is_visible_in_tree() and hovered.mouse_filter == Control.MOUSE_FILTER_STOP and hovered.get_global_rect().has_point(screen_pos):
			return true
	return false


func begin_drag(screen_pos: Vector2) -> void:
	if is_pointer_over_ui(screen_pos):
		return
	is_dragging = true
	drag_start_px = screen_pos
	drag_current_px = screen_pos
	drag_rect_changed.emit(get_drag_rect(), true)


func update_drag(screen_pos: Vector2) -> void:
	if not is_dragging:
		return
	drag_current_px = screen_pos
	drag_rect_changed.emit(get_drag_rect(), true)


func end_drag(screen_pos: Vector2) -> Array[int]:
	if not is_dragging:
		return selected_ids
	drag_current_px = screen_pos
	var rect := get_drag_rect()
	is_dragging = false
	drag_rect_changed.emit(Rect2(), false)
	if rect.size.length() < DRAG_THRESHOLD_PX:
		select_nearest_at(screen_pos)
	else:
		select_in_screen_rect(rect)
	return selected_ids


func get_drag_rect() -> Rect2:
	var min_p := Vector2(minf(drag_start_px.x, drag_current_px.x), minf(drag_start_px.y, drag_current_px.y))
	var max_p := Vector2(maxf(drag_start_px.x, drag_current_px.x), maxf(drag_start_px.y, drag_current_px.y))
	return Rect2(min_p, max_p - min_p)


func select_in_screen_rect(rect: Rect2) -> Array[int]:
	if _match == null or _camera_rig == null or _camera_rig.camera == null:
		return selected_ids
	var cam := _camera_rig.camera
	var result: Array[int] = []
	for eid in _match.state.entities.keys():
		var rec: Dictionary = _match.state.entities[eid]
		if int(rec.get("owner_id", -1)) != local_player_id:
			continue
		var pos: Vector3 = rec.get("position", Vector3.ZERO)
		pos.y = WorldMacroAdapter.get_terrain_height(pos.x, pos.z)
		var is_struct := bool(rec.get("is_structure", false))
		var h_mid := 2.2 if is_struct else 0.9
		var hit := false
		for off_y in [0.0, h_mid]:
			var pt := pos + Vector3(0.0, off_y, 0.0)
			if not cam.is_position_behind(pt) and rect.has_point(cam.unproject_position(pt)):
				hit = true
				break
		if hit:
			result.append(int(eid))
	result.sort()
	selected_ids = result
	selection_changed.emit(selected_ids)
	return selected_ids


func select_nearest_at(screen_pos: Vector2, max_px: float = 48.0) -> Array[int]:
	if _match == null or _camera_rig == null or _camera_rig.camera == null:
		return selected_ids
	var cam := _camera_rig.camera
	var best_id: int = -1
	var best_score: float = INF
	for eid in _match.state.entities.keys():
		var rec: Dictionary = _match.state.entities[eid]
		if int(rec.get("owner_id", -1)) != local_player_id:
			continue
		var pos: Vector3 = rec.get("position", Vector3.ZERO)
		pos.y = WorldMacroAdapter.get_terrain_height(pos.x, pos.z)
		var is_struct := bool(rec.get("is_structure", false))
		var def_id: StringName = rec.get("def_id", &"")
		var pick_radius := (78.0 if def_id == &"hall" else 64.0) if is_struct else max_px
		var sample_heights := [0.0, 2.2, 4.6] if is_struct else [0.0, 0.9, 1.65]
		var min_d := INF
		for off_y in sample_heights:
			var pt := pos + Vector3(0.0, float(off_y), 0.0)
			if not cam.is_position_behind(pt):
				min_d = minf(min_d, cam.unproject_position(pt).distance_to(screen_pos))
		if min_d <= pick_radius:
			# Give mobile units priority when clicking near a building
			var score := min_d + (18.0 if is_struct else 0.0)
			if score < best_score:
				best_score = score
				best_id = int(eid)
	var next_sel: Array[int] = []
	if best_id >= 0:
		next_sel.append(best_id)
	selected_ids = next_sel
	selection_changed.emit(selected_ids)
	return selected_ids


func save_control_group(group_idx: int) -> void:
	if group_idx < 1 or group_idx > 9:
		return
	control_groups[group_idx] = selected_ids.duplicate()


func recall_control_group(group_idx: int) -> Array[int]:
	if not control_groups.has(group_idx) or _match == null:
		return selected_ids
	var valid: Array[int] = []
	for eid in control_groups[group_idx]:
		if _match.state.entities.has(eid):
			valid.append(eid)
	selected_ids = valid
	selection_changed.emit(selected_ids)
	return selected_ids


func center_on_selection() -> Vector3:
	if selected_ids.is_empty() or _match == null or _camera_rig == null:
		return Vector3.ZERO
	var sum := Vector3.ZERO
	var count := 0
	for eid in selected_ids:
		if _match.state.entities.has(eid):
			var rec: Dictionary = _match.state.entities[eid]
			sum += rec.get("position", Vector3.ZERO)
			count += 1
	if count == 0:
		return Vector3.ZERO
	var centroid := sum / float(count)
	_camera_rig.focus_point(centroid)
	return centroid


func dispatch_order(order_type: StringName, target_pos: Vector3, target_entity_id: int = -1) -> Dictionary:
	if _match == null:
		return {"accepted": false, "reason": "no_match"}
	var seq := _next_sequence
	_next_sequence += 1
	var res := _match.commands.enqueue(
		_match.state.tick,
		local_player_id,
		seq,
		selected_ids,
		order_type,
		target_pos,
		target_entity_id,
		_match.state.entities
	)
	order_dispatched.emit(res)
	return res


func _dispatch_ground_order(screen_pos: Vector2, order_type: StringName) -> void:
	if _camera_rig == null or _camera_rig.camera == null or _match == null:
		return
	var cam := _camera_rig.camera
	var origin := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return
	var t := -origin.y / dir.y
	if t < 0.0:
		return
	var ground_hit := _terrain_hit_xz(origin, dir, t)

	# Context-sensitive right-click: enemy -> attack, resource -> gather, ground -> move
	if order_type == &"move":
		var enemy_id := _match.find_enemy_near(local_player_id, ground_hit, 3.0)
		if enemy_id >= 0:
			dispatch_order(&"attack", ground_hit, enemy_id)
			return
		var src_id := _match.find_source_near(ground_hit, 2.8)
		if src_id >= 0:
			dispatch_order(&"gather", ground_hit, src_id)
			return

	dispatch_order(order_type, ground_hit)


func _contains_blocking_control(node: Node, screen_pos: Vector2) -> bool:
	for child in node.get_children():
		if child is Control:
			var ctrl := child as Control
			if not ctrl.visible:
				continue
			if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP and ctrl.get_global_rect().has_point(screen_pos):
				if ctrl.has_method("_has_point") and not ctrl.call("_has_point",ctrl.get_global_transform().affine_inverse()*screen_pos):
					continue
				return true
			if _contains_blocking_control(ctrl, screen_pos):
				return true
	return false


func _on_match_restarted(_match_seed: int) -> void:
	selected_ids.clear()
	control_groups.clear()
	is_dragging = false
	pending_order_mode = &""
	cancel_placement()
	cancel_rally_mode()
	_next_sequence = 1
	selection_changed.emit(selected_ids)
	drag_rect_changed.emit(Rect2(), false)


func begin_rally_mode() -> void:
	cancel_placement()
	pending_order_mode = &""
	pending_rally_mode = true
	status_message.emit("Left-click ground to set gather point (Right-click/Esc cancels).")


func cancel_rally_mode() -> void:
	pending_rally_mode = false


func _is_only_hall_selected() -> bool:
	if selected_ids.size() != 1 or _match == null:
		return false
	var eid := selected_ids[0]
	if not _match.state.entities.has(eid):
		return false
	return _match.state.entities[eid].get("def_id") == &"hall"


func _set_rally_at_screen(screen_pos: Vector2) -> void:
	if _match == null or _camera_rig == null or _camera_rig.camera == null:
		return
	var cam := _camera_rig.camera
	var origin := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return
	var t := -origin.y / dir.y
	if t < 0.0:
		return
	var hit := _terrain_hit_xz(origin, dir, t)
	_match.set_rally_point(local_player_id, hit)
	status_message.emit("Gather point set!")


func _init_placement_ghost() -> void:
	_placement_mat_ok = StandardMaterial3D.new()
	_placement_mat_ok.albedo_color = Color(0.28, 0.90, 0.36, 0.50)
	_placement_mat_ok.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_placement_mat_ok.emission_enabled = true
	_placement_mat_ok.emission = Color(0.20, 0.78, 0.28, 1.0)
	_placement_mat_ok.emission_energy_multiplier = 0.6

	_placement_mat_bad = StandardMaterial3D.new()
	_placement_mat_bad.albedo_color = Color(0.92, 0.26, 0.22, 0.52)
	_placement_mat_bad.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_placement_mat_bad.emission_enabled = true
	_placement_mat_bad.emission = Color(0.85, 0.18, 0.14, 1.0)
	_placement_mat_bad.emission_energy_multiplier = 0.6

	_placement_ghost = MeshInstance3D.new()
	_placement_ghost.name = "PlacementGhost"
	_placement_ghost.visible = false
	var parent_3d := _match if _match != null else get_parent()
	if parent_3d != null:
		parent_3d.call_deferred("add_child", _placement_ghost)


func enter_placement(building_id: StringName) -> void:
	if _match == null:
		return
	var bdef := _match.definitions.get_building(building_id)
	if bdef == null:
		status_message.emit("Unknown building: %s" % String(building_id))
		return
	pending_build_id = building_id
	pending_order_mode = &""
	var bm := BoxMesh.new()
	var w := float(bdef.footprint.x) * _match.grid.cell_size_m
	var d := float(bdef.footprint.y) * _match.grid.cell_size_m
	bm.size = Vector3(w * 0.94, 2.4, d * 0.94)
	_placement_ghost.mesh = bm
	_placement_ghost.visible = true
	_update_placement_ghost()
	status_message.emit("Left-click to place %s (Right-click/Esc cancels)." % String(building_id).capitalize())


func cancel_placement() -> void:
	pending_build_id = &""
	_placement_cell = Vector2i(-1, -1)
	if _placement_ghost != null:
		_placement_ghost.visible = false


func _update_placement_ghost() -> void:
	if _match == null or _camera_rig == null or _camera_rig.camera == null or _placement_ghost == null:
		return
	var bdef := _match.definitions.get_building(pending_build_id)
	if bdef == null:
		cancel_placement()
		return
	var vp := get_viewport()
	if vp == null:
		return
	var mpos := vp.get_mouse_position()
	var cam := _camera_rig.camera
	var origin := cam.project_ray_origin(mpos)
	var dir := cam.project_ray_normal(mpos)
	if absf(dir.y) < 0.0001:
		return
	var t := -origin.y / dir.y
	if t < 0.0:
		return
	var hit := _terrain_hit_xz(origin, dir, t)
	var cell := _match.grid.world_to_cell(hit)
	var site := Vector2i(cell.x - int(bdef.footprint.x / 2), cell.y - int(bdef.footprint.y / 2))
	_placement_cell = site
	var center_w := Vector3(
		(float(site.x) + float(bdef.footprint.x) * 0.5) * _match.grid.cell_size_m,
		1.2,
		(float(site.y) + float(bdef.footprint.y) * 0.5) * _match.grid.cell_size_m
	)
	center_w.y = WorldMacroAdapter.get_terrain_height(center_w.x, center_w.z) + .65
	_placement_ghost.global_position = center_w
	var can_afford: bool = true
	for k in bdef.cost.keys():
		if _match.economy.get_stock(local_player_id, StringName(k)) < int(bdef.cost[k]):
			can_afford = false
			break
	var can_place: bool = bool(_match.grid.can_reserve_footprint(site, bdef.footprint, true))
	_placement_ghost.material_override = _placement_mat_ok if (can_place and can_afford) else _placement_mat_bad


func _try_confirm_placement() -> void:
	if _match == null or pending_build_id == &"":
		return
	var bid := pending_build_id
	if _placement_cell.x < 0:
		status_message.emit("Move cursor over valid ground.")
		return
	var res := _match.issue_build(local_player_id, bid, _placement_cell)
	if bool(res.get("placed", false)):
		cancel_placement()
		status_message.emit("%s placed!" % String(bid).capitalize())
	else:
		status_message.emit("Cannot place %s (%s)." % [String(bid).capitalize(), String(res.get("reason", "blocked"))])


# Refine the ray on the heightfield, then return planar simulation coordinates.
func _terrain_hit_xz(origin: Vector3, direction: Vector3, t: float) -> Vector3:
	# Search from the camera so the back slope cannot steal a summit click.
	var low := maxf(0.0,(origin.y-65.0)/-direction.y)
	var end := t + 4.0/-direction.y
	while low < end:
		var high := minf(low+1.25,end)
		var p := origin + direction*high
		if p.y <= WorldMacroAdapter.get_terrain_height(p.x,p.z):
			for i in 8:
				var mid := (low+high)*.5
				p = origin + direction*mid
				if p.y > WorldMacroAdapter.get_terrain_height(p.x,p.z):
					low = mid
				else:
					high = mid
			return Vector3(p.x,0,p.z)
		low = high
	var fallback := origin + direction*t
	return Vector3(fallback.x,0,fallback.z)
