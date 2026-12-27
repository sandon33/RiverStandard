class_name EntityViewManager
extends Node3D

## Binds MatchState.entities to live 3D nodes:
## - Fresh CC0 KayKit Medieval team-colored buildings (Castle/Hall, House, Barracks/Yard, Lumbermill/Depot)
## Displays 3D brass selection rings, team discs, and drives Idle / Walk / Chop / Attack animations.

var _match: MatchController
var _match_input: MatchInput
var _views: Dictionary = {} # entity_id -> Node3D
var _rings: Dictionary = {} # entity_id -> MeshInstance3D
var _anims: Dictionary = {} # entity_id -> AnimationPlayer
var _skels: Dictionary = {} # entity_id -> Dictionary {skel, rest, bones}
var _last_pos: Dictionary = {} # entity_id -> Vector3
var _target_yaw: Dictionary = {} # entity_id -> float
var _move_hold: Dictionary = {} # entity_id -> float seconds remaining
var _oneshot_hold: Dictionary = {} # entity_id -> float seconds remaining
var _anim_phase: float = 0.0

var _buildings_blue: Dictionary = {}
var _buildings_red: Dictionary = {}
var _glb_workers: Array[PackedScene] = []
var _glb_guard: PackedScene
var _glb_hall_fallback: PackedScene
var _glb_yard_fallback: PackedScene
var _glb_house_fallback: PackedScene
var _glb_depot_fallback: PackedScene
var _ual_lib_male: AnimationLibrary

var _mat_team1: StandardMaterial3D
var _mat_team2: StandardMaterial3D
var _mat_ring: StandardMaterial3D


func _ready() -> void:
	_buildings_blue = {
		&"hall": load("res://assets/models/buildings/kaykit_medieval/blue/building_castle_blue.gltf") as PackedScene,
		&"house": load("res://assets/models/buildings/kaykit_medieval/blue/building_home_A_blue.gltf") as PackedScene,
		&"depot": load("res://assets/models/buildings/kaykit_medieval/blue/building_lumbermill_blue.gltf") as PackedScene,
		&"plot": load("res://assets/models/buildings/kaykit_medieval/blue/building_windmill_blue.gltf") as PackedScene,
		&"yard": load("res://assets/models/buildings/kaykit_medieval/blue/building_barracks_blue.gltf") as PackedScene,
		&"tower": load("res://assets/models/buildings/kaykit_medieval/blue/building_tower_A_blue.gltf") as PackedScene,
		&"stable": load("res://assets/models/buildings/kaykit_medieval/blue/building_home_B_blue.gltf") as PackedScene,
		&"workshop": load("res://assets/models/buildings/kaykit_medieval/blue/building_blacksmith_blue.gltf") as PackedScene,
	}
	_buildings_red = {
		&"hall": load("res://assets/models/buildings/kaykit_medieval/red/building_castle_red.gltf") as PackedScene,
		&"house": load("res://assets/models/buildings/kaykit_medieval/red/building_home_A_red.gltf") as PackedScene,
		&"depot": load("res://assets/models/buildings/kaykit_medieval/red/building_lumbermill_red.gltf") as PackedScene,
		&"plot": load("res://assets/models/buildings/kaykit_medieval/red/building_windmill_red.gltf") as PackedScene,
		&"yard": load("res://assets/models/buildings/kaykit_medieval/red/building_barracks_red.gltf") as PackedScene,
		&"tower": load("res://assets/models/buildings/kaykit_medieval/red/building_tower_A_red.gltf") as PackedScene,
		&"stable": load("res://assets/models/buildings/kaykit_medieval/red/building_home_B_red.gltf") as PackedScene,
		&"workshop": load("res://assets/models/buildings/kaykit_medieval/red/building_blacksmith_red.gltf") as PackedScene,
	}

	_glb_hall_fallback = load("res://assets/models/buildings/B01_hall_new.glb") as PackedScene
	_glb_yard_fallback = load("res://assets/models/buildings/B04_yard.glb") as PackedScene
	_glb_house_fallback = load("res://assets/models/buildings/B02_house.glb") as PackedScene
	_glb_depot_fallback = load("res://assets/models/buildings/B03_depot.glb") as PackedScene
	_ual_lib_male = load("res://assets/animations/universal/rts_villager_male_anims.tres") as AnimationLibrary

	_glb_workers = [
		preload("res://assets/models/character/F01_Martha.glb"),
		preload("res://assets/models/character/F02_Elin.glb"),
		preload("res://assets/models/character/F03_Rosa.glb"),
		preload("res://assets/models/character/F04_Nell.glb"),
		preload("res://assets/models/character/F05_Ada.glb"),
		preload("res://assets/models/character/M01_Edwin.glb"),
		preload("res://assets/models/character/M02_Bram.glb"),
		preload("res://assets/models/character/M03_Rowan.glb"),
		preload("res://assets/models/character/M04_Hugh.glb"),
		preload("res://assets/models/character/M05_Alden.glb"),
	]
	_glb_guard = load("res://assets/models/units/quaternius_cc0/knight_guard.glb") as PackedScene
	if _glb_guard == null:
		_glb_guard = load("res://assets/models/units/U02_guard_rigged.glb") as PackedScene

	_mat_team1 = StandardMaterial3D.new()
	_mat_team1.albedo_color = Color(0.22, 0.42, 0.72, 1.0)
	_mat_team1.roughness = 0.85

	_mat_team2 = StandardMaterial3D.new()
	_mat_team2.albedo_color = Color(0.76, 0.25, 0.20, 1.0)
	_mat_team2.roughness = 0.85

	_mat_ring = StandardMaterial3D.new()
	_mat_ring.albedo_color = Color(0.95, 0.80, 0.30, 1.0)
	_mat_ring.emission_enabled = true
	_mat_ring.emission = Color(0.88, 0.70, 0.20, 1.0)
	_mat_ring.emission_energy_multiplier = 0.85
	_mat_ring.roughness = 0.35

	_match = get_node_or_null("..") as MatchController
	_match_input = get_node_or_null("../MatchInput") as MatchInput
	if _match != null:
		_match.match_initialized.connect(_on_match_reset)
		_match.match_restarted.connect(func(_s): _on_match_reset({}))
		_match.entity_spawned.connect(_ensure_entity_view)
		_match.entity_removed.connect(_remove_entity_view)
		sync_all()
	if _match_input != null:
		_match_input.selection_changed.connect(_on_selection_changed)


func _process(delta: float) -> void:
	if _match == null:
		return
	_anim_phase += delta
	for eid in _views.keys():
		if not _match.state.entities.has(eid):
			continue
		var rec: Dictionary = _match.state.entities[eid]
		var view: Node3D = _views[eid]
		var next_pos: Vector3 = rec.get("position", Vector3.ZERO)
		var prev_pos: Vector3 = _last_pos.get(eid, next_pos)
		var is_struct: bool = bool(rec.get("is_structure", false))
		var move_vec := next_pos - prev_pos
		move_vec.y = 0.0
		var moved_now := move_vec.length() > 0.002

		if moved_now:
			_move_hold[eid] = 0.28
		elif _move_hold.has(eid):
			_move_hold[eid] = maxf(0.0, float(_move_hold[eid]) - delta)

		var sim_moving := false
		if not is_struct and _match.movement != null:
			var mst: Dictionary = _match.movement.get_unit_state(eid)
			if not mst.is_empty():
				sim_moving = not bool(mst.get("arrived", true))
		var is_moving := moved_now or sim_moving or float(_move_hold.get(eid, 0.0)) > 0.0

		# Use the unit's true constant simulation speed (never divide 20 Hz tick deltas by render delta!)
		var unit_speed := 2.2
		if not is_struct and _match.definitions != null:
			var udef: UnitDef = _match.definitions.get_unit(rec.get("def_id", &"worker"))
			if udef != null:
				unit_speed = udef.speed_mps
		var is_running := is_moving and unit_speed >= 3.6

		# Ground every entity flush on the undulating heightfield terrain
		next_pos.y = WorldMacroAdapter.get_terrain_height(next_pos.x, next_pos.z)
		# Smoothly interpolate world position (eliminates 20 Hz tick snapping)
		if is_struct or view.position.distance_to(next_pos) > 4.0:
			view.position = next_pos
		else:
			view.position = view.position.lerp(next_pos, clampf(delta * 12.0, 0.0, 1.0))
		_last_pos[eid] = next_pos
		view.visible = _visible_to_player(rec)

		# Smoothly interpolate facing yaw toward movement direction,
		# or inward toward the town campfire when idling nearby
		if moved_now and not is_struct:
			_target_yaw[eid] = atan2(move_vec.x, move_vec.z)
		elif not is_moving and not is_struct and not bool(rec.get("gathering", false)):
			var oid := int(rec.get("owner_id", 1))
			if _match.campfire_positions.has(oid):
				var fpos: Vector3 = _match.campfire_positions[oid]
				var to_fire := Vector3(fpos.x - next_pos.x, 0.0, fpos.z - next_pos.z)
				if to_fire.length() > 0.25 and to_fire.length() <= 4.6:
					_target_yaw[eid] = atan2(to_fire.x, to_fire.z)
		if _target_yaw.has(eid) and not is_struct:
			view.rotation.y = lerp_angle(view.rotation.y, float(_target_yaw[eid]), clampf(delta * 10.0, 0.0, 1.0))

		# Let one-shot animations (Jump / Attack / Hit / Death) finish before switching back
		if _oneshot_hold.has(eid) and float(_oneshot_hold[eid]) > 0.0:
			_oneshot_hold[eid] = float(_oneshot_hold[eid]) - delta
			continue

		var is_gathering := bool(rec.get("gathering", false))
		# Drive rigged unit animations at a steady, natural pace (zero ramp-up!)
		if _anims.has(eid):
			var ap: AnimationPlayer = _anims[eid]
			var is_guard: bool = rec.get("def_id") == &"guard"
			var want := ""
			var want_speed := 1.0
			var worker: Dictionary = _match.economy.workers.get(eid,{})
			var site: Dictionary = _match.state.entities.get(rec.get("building_site",-1),{})
			var cargo: StringName = worker.get("cargo_kind",&"")
			if not site.is_empty() and not is_moving and _match.movement.get_unit_state(eid).get("arrived", false):
				var to_site: Vector3 = site.position-next_pos
				_target_yaw[eid] = atan2(to_site.x,to_site.z)
				want = "Build"
			elif worker.get("state",-1) == EconomySystem.WorkerState.TO_DEPOT and worker.get("cargo",0)>0 and cargo != &"food":
				if cargo == &"wood":
					want = "CarryWood"
				elif cargo == &"gold":
					want = "CarryGold"
				elif cargo == &"copper":
					want = "CarryCopper"
				elif cargo == &"iron":
					want = "CarryIron"
				elif cargo == &"food":
					want = "CarryFoodBox"
				else:
					want = "CarryStone"
			elif is_gathering:
				var source: Dictionary = _match.economy.sources.get(worker.get("source_id",-1),{})
				match source.get("kind",&"food"):
					&"wood": want = "Chop"
					&"stone", &"gold", &"iron", &"copper", &"sulfur": want = "Mine"
					_: want = source.get("activity","Gather")
				var facing: Vector3 = source.get("position",next_pos)-next_pos
				if facing.length_squared()>.01: _target_yaw[eid] = atan2(facing.x,facing.z)
				want_speed = 1.0
			elif is_running:
				want = _pick_anim(ap, ["Jog_Fwd", "Sprint", "Run", "Walk"])
				want_speed = 1.0
			elif is_moving:
				want = _pick_anim(ap, ["Walk", "Walking", "Jog_Fwd", "Run"])
				want_speed = 1.0
			else:
				var idle_cands: Array[String] = ["Idle"]
				if is_guard:
					idle_cands = ["Sword_Idle", "Idle"]
				want = _pick_anim(ap, idle_cands)
				want_speed = 0.85
			ap.speed_scale = want_speed
			if want != "" and (not ap.is_playing() or ap.current_animation != want):
				ap.play(want)
		elif _skels.has(eid):
			_drive_procedural_pose(_skels[eid], float(eid) * 0.73, is_moving, is_gathering)


func _pick_anim(ap: AnimationPlayer, candidates: Array[String]) -> String:
	var list := ap.get_animation_list()
	for c in candidates:
		if ap.has_animation(c):
			return c
		var cl := c.to_lower()
		for anim_name in list:
			if String(anim_name).to_lower().find(cl) >= 0:
				return String(anim_name)
	return ""


func _visible_to_player(rec: Dictionary) -> bool:
	return rec.get("owner_id") == 1 or _match.vision.is_cell_visible(1, rec["cell"])


func _on_match_reset(_data) -> void:
	clear_all()
	sync_all()


func clear_all() -> void:
	for child in get_children():
		if child.has_meta("dying"): child.queue_free()
	for eid in _views.keys():
		var n: Node3D = _views[eid]
		if is_instance_valid(n):
			n.queue_free()
	_views.clear()
	_rings.clear()
	_anims.clear()
	_skels.clear()
	_last_pos.clear()
	_target_yaw.clear()
	_move_hold.clear()
	_oneshot_hold.clear()


func sync_all() -> void:
	if _match == null:
		return
	for eid in _match.state.entities.keys():
		_ensure_entity_view(int(eid))
	if _match_input != null:
		_on_selection_changed(_match_input.selected_ids)


func view_count() -> int:
	return _views.size()


func is_selection_ring_visible(entity_id: int) -> bool:
	if not _rings.has(entity_id):
		return false
	return (_rings[entity_id] as MeshInstance3D).visible


func _ensure_entity_view(entity_id: int) -> void:
	if _views.has(entity_id) or _match == null or not _match.state.entities.has(entity_id):
		return
	var rec: Dictionary = _match.state.entities[entity_id]
	var def_id: StringName = rec.get("def_id", &"")
	var owner_id := int(rec.get("owner_id", 1))
	var is_struct := bool(rec.get("is_structure", false))

	var root_n := Node3D.new()
	root_n.name = "Entity_%d_%s" % [entity_id, String(def_id)]
	var start_pos: Vector3 = rec.get("position", Vector3.ZERO)
	root_n.position = start_pos
	_last_pos[entity_id] = start_pos
	root_n.visible = _visible_to_player(rec)

	var model: Node3D = _instantiate_model(def_id, owner_id, entity_id)
	root_n.add_child(model)

	# Normalize KayKit building & rigged unit scale/grounding automatically
	if is_struct:
		var target_w := 7.2 if def_id == &"hall" else (6.0 if (def_id == &"yard" or def_id == &"stable" or def_id == &"workshop") else (4.0 if def_id == &"tower" else (4.2 if def_id == &"house" else 4.6)))
		_fit_to_footprint(model, target_w * 0.70)
		model.rotation_degrees.y = 180.0 if owner_id == 2 else 0.0
	else:
		# Quaternius GLBs are already authored in real-world meters (Y-up, grounded at y=0)
		model.scale = Vector3.ONE * 0.78
		model.position = Vector3.ZERO

	# Cache AnimationPlayer (attach gender-matched Universal Animation Library to Quaternius villagers!)
	var ap := _find_animation_player(model)
	if ap == null and not is_struct and model.find_children("*", "Skeleton3D", true, false).size() > 0:
		var lib: AnimationLibrary = _ual_lib_male
		if lib != null:
			ap = AnimationPlayer.new()
			ap.name = "UALPlayer"
			ap.active = true
			ap.speed_scale = 1.0
			ap.callback_mode_process = AnimationPlayer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
			model.add_child(ap)
			ap.add_animation_library("", lib)
	if ap != null:
		if def_id == &"worker":
			for clip in ["Idle","Walk","Run","Gather","Chop","Mine","CarryWood","CarryStone","CarryGold","CarryCopper","CarryIron","CarryFoodBox","Build","Farm","Fishing"]:
				if ap.has_animation(clip):
					ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_anims[entity_id] = ap
		var idle_cands: Array[String] = ["Idle"]
		if def_id == &"guard":
			idle_cands = ["Sword_Idle", "Idle"]
		var idle_name := _pick_anim(ap, idle_cands)
		if idle_name != "":
			ap.play(idle_name)
			var anim_res := ap.get_animation(idle_name)
			if anim_res != null:
				ap.seek(fmod(float(entity_id) * 0.61, maxf(0.1, anim_res.length)), true)
	elif not is_struct:
		var sk_info := _capture_skeleton_rig(model, def_id)
		if not sk_info.is_empty():
			_skels[entity_id] = sk_info
			_drive_procedural_pose(sk_info, float(entity_id) * 0.73, false, false)

	# Team indicator base disc (hidden per user request; golden SelectionRing shows when selected)
	var base_radius := 4.4 if def_id == &"hall" else (3.1 if def_id == &"yard" else (2.0 if is_struct else 0.55)) * 0.7
	var team_disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = base_radius
	dm.bottom_radius = base_radius
	dm.height = 0.06
	team_disc.visible = false
	team_disc.mesh = dm
	team_disc.position = Vector3(0.0, 0.03, 0.0)
	team_disc.material_override = _mat_team1 if owner_id == 1 else _mat_team2
	root_n.add_child(team_disc)

	# Selection ring (shown only when selected)
	var ring := MeshInstance3D.new()
	ring.name = "SelectionRing"
	var rm := TorusMesh.new()
	rm.inner_radius = base_radius + 0.08
	rm.outer_radius = base_radius + 0.28
	ring.mesh = rm
	ring.position = Vector3(0.0, 0.09, 0.0)
	ring.material_override = _mat_ring
	ring.visible = false
	root_n.add_child(ring)

	add_child(root_n)
	_views[entity_id] = root_n
	_rings[entity_id] = ring


func _remove_entity_view(entity_id: int) -> void:
	if _views.has(entity_id):
		var n: Node3D = _views[entity_id]
		if is_instance_valid(n):
			var player: AnimationPlayer = _anims.get(entity_id)
			if n.visible and player and player.has_animation("Death") and n.name.ends_with("_worker"):
				n.set_meta("dying",true)
				for i in range(1,n.get_child_count()): n.get_child(i).hide()
				player.speed_scale = 1.0
				player.get_animation("Death").loop_mode = Animation.LOOP_NONE
				player.animation_finished.connect(func(_clip): n.queue_free(),CONNECT_ONE_SHOT)
				player.play("Death")
			else:
				n.queue_free()
		_views.erase(entity_id)
	_rings.erase(entity_id)
	_anims.erase(entity_id)
	_skels.erase(entity_id)
	_last_pos.erase(entity_id)
	_target_yaw.erase(entity_id)
	_move_hold.erase(entity_id)
	_oneshot_hold.erase(entity_id)


func _on_selection_changed(selected_ids: Array[int]) -> void:
	for eid in _rings.keys():
		var ring: MeshInstance3D = _rings[eid]
		if is_instance_valid(ring):
			ring.visible = selected_ids.has(int(eid))


func _instantiate_model(def_id: StringName, owner_id: int, entity_id: int = 0) -> Node3D:
	var bmap := _buildings_blue if owner_id == 1 else _buildings_red
	if bmap.has(def_id) and bmap[def_id] != null:
		return (bmap[def_id] as PackedScene).instantiate() as Node3D

	if def_id == &"hall" and _glb_hall_fallback != null:
		return _glb_hall_fallback.instantiate() as Node3D
	if def_id == &"yard" and _glb_yard_fallback != null:
		return _glb_yard_fallback.instantiate() as Node3D
	if def_id == &"house" and _glb_house_fallback != null:
		return _glb_house_fallback.instantiate() as Node3D
	if def_id == &"depot" and _glb_depot_fallback != null:
		return _glb_depot_fallback.instantiate() as Node3D
	if def_id == &"worker":
		return _glb_workers[entity_id % _glb_workers.size()].instantiate() as Node3D
	if def_id == &"guard" and _glb_guard != null:
		return _glb_guard.instantiate() as Node3D

	var ph := MeshInstance3D.new()
	ph.set_meta("placeholder", true)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 1.6, 0.7)
	ph.position = Vector3(0, 0.8, 0)
	ph.mesh = bm
	return ph


func _compute_aabb(node: Node3D) -> AABB:
	var combined := AABB()
	var has_box := false
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		var local_box: AABB = mi.mesh.get_aabb()
		var xf := node.global_transform.affine_inverse() * mi.global_transform if node.is_inside_tree() else mi.transform
		var world_box := xf * local_box
		if not has_box:
			combined = world_box
			has_box = true
		else:
			combined = combined.merge(world_box)
	return combined if has_box else AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))


func _fit_to_footprint(model: Node3D, target_width: float) -> void:
	var box := _compute_aabb(model)
	var max_horiz := maxf(box.size.x, maxf(box.size.z, 0.001))
	var s := target_width / max_horiz
	model.scale = Vector3(s, s, s)
	var center_x := (box.position.x + box.end.x) * 0.5
	var center_z := (box.position.z + box.end.z) * 0.5
	model.position = Vector3(-center_x * s, -box.position.y * s, -center_z * s)


func _fit_to_height(model: Node3D, target_height: float) -> void:
	var box := _compute_aabb(model)
	var raw_h := maxf(box.size.y, 0.001)
	var s := target_height / raw_h
	model.scale = Vector3(s, s, s)
	model.position = Vector3(0.0, -box.position.y * s, 0.0)


func _tint_unit_team(model: Node3D, owner_id: int) -> void:
	var mat := StandardMaterial3D.new()
	# Crisp deep royal blue / warm crimson so rigged silhouettes pop against bright grass
	mat.albedo_color = Color(0.18, 0.34, 0.62) if owner_id == 1 else Color(0.68, 0.22, 0.18)
	mat.roughness = 0.62
	mat.metallic = 0.08
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var orig: Material = mi.mesh.surface_get_material(i)
			var std := orig as StandardMaterial3D
			if std == null or std.albedo_texture == null:
				mi.set_surface_override_material(i, mat)


func _capture_skeleton_rig(node: Node, def_id: StringName = &"worker") -> Dictionary:
	var sks := node.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return {}
	var sk := sks[0] as Skeleton3D
	var bones := {}
	var rest := {}
	for bname in ["UpperArm.L", "UpperArm.R", "LowerArm.L", "LowerArm.R", "UpperLeg.L", "UpperLeg.R", "Torso"]:
		var idx := sk.find_bone(bname)
		if idx >= 0:
			bones[bname] = idx
			rest[bname] = sk.get_bone_rest(idx).basis.get_rotation_quaternion()
	if bones.is_empty():
		return {}
	return {"skel": sk, "bones": bones, "rest": rest, "def_id": def_id}


func _drive_procedural_pose(info: Dictionary, phase_off: float, is_moving: bool, is_gathering: bool) -> void:
	var sk: Skeleton3D = info["skel"]
	if not is_instance_valid(sk):
		return
	var bones: Dictionary = info["bones"]
	var rest: Dictionary = info["rest"]
	var t := _anim_phase + phase_off

	# Relax arms naturally down from T-pose (rotates down along torso)
	var relax_z := -1.18
	var idle_breathe := sin(t * 2.1) * 0.04
	var walk_swing := sin(t * 9.5) * 0.45 if is_moving else 0.0
	var chop_swing := (sin(t * 11.0) * 0.75 + 0.55) if is_gathering else 0.0

	if bones.has("UpperArm.L"):
		var q: Quaternion = rest["UpperArm.L"]
		var drop := Quaternion(Vector3(1, 0, 0), relax_z + idle_breathe - walk_swing * 0.6)
		sk.set_bone_pose_rotation(bones["UpperArm.L"], q * drop)
	if bones.has("UpperArm.R"):
		var q: Quaternion = rest["UpperArm.R"]
		var drop := Quaternion(Vector3(1, 0, 0), relax_z + idle_breathe + walk_swing * 0.6 - chop_swing)
		sk.set_bone_pose_rotation(bones["UpperArm.R"], q * drop)
	if bones.has("LowerArm.L"):
		var q: Quaternion = rest["LowerArm.L"]
		sk.set_bone_pose_rotation(bones["LowerArm.L"], q * Quaternion(Vector3(1, 0, 0), -0.18))
	if bones.has("LowerArm.R"):
		var q: Quaternion = rest["LowerArm.R"]
		sk.set_bone_pose_rotation(bones["LowerArm.R"], q * Quaternion(Vector3(1, 0, 0), -0.25 - (0.35 if is_gathering else 0.0)))
	if bones.has("UpperLeg.L"):
		var q: Quaternion = rest["UpperLeg.L"]
		sk.set_bone_pose_rotation(bones["UpperLeg.L"], q * Quaternion(Vector3(1, 0, 0), walk_swing * 0.55))
	if bones.has("UpperLeg.R"):
		var q: Quaternion = rest["UpperLeg.R"]
		sk.set_bone_pose_rotation(bones["UpperLeg.R"], q * Quaternion(Vector3(1, 0, 0), -walk_swing * 0.55))
	if bones.has("Torso"):
		var q: Quaternion = rest["Torso"]
		sk.set_bone_pose_rotation(bones["Torso"], q * Quaternion(Vector3(1, 0, 0), idle_breathe * 0.5 + (0.14 if is_gathering else 0.0)))


func play_unit_anim(entity_id: int, anim_key: String, oneshot_s: float = 0.0) -> bool:
	if not _anims.has(entity_id):
		return false
	var ap: AnimationPlayer = _anims[entity_id]
	var found := _pick_anim(ap, [anim_key])
	if found == "":
		return false
	ap.play(found)
	if oneshot_s > 0.0:
		_oneshot_hold[entity_id] = oneshot_s
	return true


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c in node.get_children():
		var found := _find_animation_player(c)
		if found != null:
			return found
	return null
