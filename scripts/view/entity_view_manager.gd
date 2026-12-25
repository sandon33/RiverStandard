class_name EntityViewManager
extends Node3D

## Binds MatchState.entities to live 3D nodes using exported Blender GLBs
## (B01_hall, B04_yard, U01, U02_guard) and tagged placeholders (house, depot).
## Displays 3D brass selection rings, team discs, and U01 Chop animation.

var _match: MatchController
var _match_input: MatchInput
var _views: Dictionary = {} # entity_id -> Node3D
var _rings: Dictionary = {} # entity_id -> MeshInstance3D
var _anims: Dictionary = {} # entity_id -> AnimationPlayer

var _glb_hall: PackedScene
var _glb_yard: PackedScene
var _glb_house: PackedScene
var _glb_depot: PackedScene
var _glb_worker: PackedScene
var _glb_guard: PackedScene

var _mat_team1: StandardMaterial3D
var _mat_team2: StandardMaterial3D
var _mat_ring: StandardMaterial3D


func _ready() -> void:
	_glb_hall = load("res://assets/models/buildings/B01_hall_new.glb") as PackedScene
	_glb_yard = load("res://assets/models/buildings/B04_yard.glb") as PackedScene
	_glb_house = load("res://assets/models/buildings/B02_house.glb") as PackedScene
	_glb_depot = load("res://assets/models/buildings/B03_depot.glb") as PackedScene
	_glb_worker = load("res://assets/models/units/U01.glb") as PackedScene
	_glb_guard = load("res://assets/models/units/U02_guard.glb") as PackedScene

	_mat_team1 = StandardMaterial3D.new()
	_mat_team1.albedo_color = Color(0.22, 0.37, 0.57, 1.0) # indigo team ring
	_mat_team1.roughness = 0.85

	_mat_team2 = StandardMaterial3D.new()
	_mat_team2.albedo_color = Color(0.66, 0.27, 0.22, 1.0) # terracotta enemy ring
	_mat_team2.roughness = 0.85

	_mat_ring = StandardMaterial3D.new()
	_mat_ring.albedo_color = Color(0.92, 0.78, 0.32, 1.0) # bright brass selection ring
	_mat_ring.emission_enabled = true
	_mat_ring.emission = Color(0.85, 0.68, 0.22, 1.0)
	_mat_ring.emission_energy_multiplier = 0.8
	_mat_ring.roughness = 0.4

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


func _process(_delta: float) -> void:
	if _match == null:
		return
	for eid in _views.keys():
		if not _match.state.entities.has(eid):
			continue
		var rec: Dictionary = _match.state.entities[eid]
		var view: Node3D = _views[eid]
		view.position = rec.get("position", Vector3.ZERO)
		view.visible = _visible_to_player(rec)
		# Drive U01 Chop animation while gathering
		if _anims.has(eid):
			var ap: AnimationPlayer = _anims[eid]
			var is_gathering := bool(rec.get("gathering", false))
			if is_gathering and ap.has_animation("Chop"):
				if not ap.is_playing() or ap.current_animation != "Chop":
					ap.play("Chop")
			elif ap.is_playing():
				ap.stop()


func _visible_to_player(rec: Dictionary) -> bool:
	return rec.get("owner_id") == 1 or _match.vision.is_cell_visible(1, rec["cell"])


func _on_match_reset(_data) -> void:
	clear_all()
	sync_all()


func clear_all() -> void:
	for eid in _views.keys():
		var n: Node3D = _views[eid]
		if is_instance_valid(n):
			n.queue_free()
	_views.clear()
	_rings.clear()
	_anims.clear()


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
	root_n.position = rec.get("position", Vector3.ZERO)
	root_n.visible = _visible_to_player(rec)

	var model: Node3D = _instantiate_model(def_id)
	root_n.add_child(model)
	if def_id == &"hall" and _glb_hall != null:
		# Face courtyard toward south/camera, apply crisp PBR materials, add team flag pole
		model.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		_apply_hall_materials(model)
		var team_mat := _mat_team1 if owner_id == 1 else _mat_team2
		_hall_piece(root_n, Vector3(0.0, 6.4, 0.0), Vector3(0.14, 2.2, 0.14), team_mat)
		_hall_piece(root_n, Vector3(0.8, 7.1, 0.0), Vector3(1.5, 0.9, 0.06), team_mat)

	# Cache AnimationPlayer for rigged U01 workers
	var ap := _find_animation_player(model)
	if ap != null:
		_anims[entity_id] = ap

	# Team indicator base disc
	var base_radius := 4.2 if def_id == &"hall" else (3.1 if def_id == &"yard" else (1.9 if is_struct else 0.55))
	var team_disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = base_radius
	dm.bottom_radius = base_radius
	dm.height = 0.06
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
			n.queue_free()
		_views.erase(entity_id)
	_rings.erase(entity_id)
	_anims.erase(entity_id)


func _on_selection_changed(selected_ids: Array[int]) -> void:
	for eid in _rings.keys():
		var ring: MeshInstance3D = _rings[eid]
		if is_instance_valid(ring):
			ring.visible = selected_ids.has(int(eid))


func _instantiate_model(def_id: StringName) -> Node3D:
	if def_id == &"hall" and _glb_hall != null:
		return _glb_hall.instantiate() as Node3D
	if def_id == &"yard" and _glb_yard != null:
		return _glb_yard.instantiate() as Node3D
	if def_id == &"house" and _glb_house != null:
		return _glb_house.instantiate() as Node3D
	if def_id == &"depot" and _glb_depot != null:
		return _glb_depot.instantiate() as Node3D
	if def_id == &"worker" and _glb_worker != null:
		return _glb_worker.instantiate() as Node3D
	if def_id == &"guard" and _glb_guard != null:
		return _glb_guard.instantiate() as Node3D

	# Clearly tagged placeholder geometry for house/depot/bow/rider/ram
	var ph := MeshInstance3D.new()
	ph.set_meta("placeholder", true)
	var bm := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.9
	match def_id:
		&"house":
			bm.size = Vector3(3.4, 2.2, 3.4)
			ph.position = Vector3(0, 1.1, 0)
			mat.albedo_color = Color(0.76, 0.63, 0.44)
		&"depot":
			bm.size = Vector3(3.6, 1.8, 3.6)
			ph.position = Vector3(0, 0.9, 0)
			mat.albedo_color = Color(0.62, 0.48, 0.34)
		_:
			bm.size = Vector3(0.7, 1.6, 0.7)
			ph.position = Vector3(0, 0.8, 0)
			mat.albedo_color = Color(0.68, 0.52, 0.38)
	ph.mesh = bm
	ph.material_override = mat
	return ph


func _detail_hall(model: Node3D, dye: Material) -> void:
	var roof := ShaderMaterial.new()
	roof.shader = preload("res://shaders/hall_roof.gdshader")
	for part in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var mat: Material = part.mesh.surface_get_material(i)
			if mat and mat.resource_name == "M_Reed":
				part.set_surface_override_material(i, roof)
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color("#593b2a")
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#998269")
	_hall_piece(model, Vector3(0, .23, 0), Vector3(8.2,.46,8.2), stone)
	_hall_piece(model, Vector3(0, 3.08, 0), Vector3(8.7,.24,8.7), timber)
	for x in [-3.9, -1.1, 1.1, 3.9]:
		_hall_piece(model, Vector3(x,1.6,4), Vector3(.24,3.2,.28), timber)
	for x in [-2.5, 2.5]:
		_hall_piece(model, Vector3(x,1.87,4.04), Vector3(1.3,1.42,.14), timber)
		_hall_piece(model, Vector3(x,1.87,4.13), Vector3(.2,1.42,.1), stone)
		_hall_piece(model, Vector3(x,1.1,4.1), Vector3(1.6,.14,.35), stone)
	_hall_piece(model, Vector3(0,1.3,4.1), Vector3(2,2.6,.28), timber)
	_hall_piece(model, Vector3(0,2.65,4.5), Vector3(2.7,.22,1.3), dye)
	_hall_piece(model, Vector3(0,.16,4.55), Vector3(2.7,.32,1.1), stone)
	_hall_piece(model, Vector3(1,7.18,0), Vector3(2,1.24,.07), dye)
	_hall_piece(model, Vector3(.55,7.18,0), Vector3(.19,1.25,.09), stone)


func _apply_hall_materials(model: Node3D) -> void:
	var palette := {
		"rooftile2": Color(0.58, 0.21, 0.10),
		"main plaster": Color(0.82, 0.76, 0.66),
		"ground": Color(0.50, 0.41, 0.28),
		"training_grounds": Color(0.52, 0.43, 0.29),
		"Stone": Color(0.42, 0.40, 0.37),
		"wood beams": Color(0.22, 0.13, 0.08),
		"wood.002": Color(0.18, 0.11, 0.06),
		"light wood": Color(0.48, 0.35, 0.19),
		"Barrel Wood": Color(0.42, 0.29, 0.15),
		"Material.003": Color(0.26, 0.16, 0.08),
		"Material.004": Color(0.23, 0.40, 0.13),
		"Material.020": Color(0.48, 0.40, 0.27),
		"glass": Color(0.18, 0.24, 0.30),
		"metal": Color(0.36, 0.38, 0.42),
		"Silver": Color(0.68, 0.70, 0.72),
		"door metal": Color(0.14, 0.14, 0.16),
		"Leather": Color(0.19, 0.13, 0.08),
		"Archery target": Color(0.54, 0.38, 0.21),
		"Material": Color(0.58, 0.48, 0.36),
	}
	var cache: Dictionary = {}
	for key in palette.keys():
		var m := StandardMaterial3D.new()
		m.albedo_color = palette[key]
		if key in ["metal", "Silver", "door metal"]:
			m.metallic = 0.7
			m.roughness = 0.38
		elif key == "glass":
			m.roughness = 0.2
		else:
			m.roughness = 0.88
		cache[key] = m
	var fallback := StandardMaterial3D.new()
	fallback.albedo_color = Color(0.52, 0.44, 0.34)
	fallback.roughness = 0.9

	for part in model.find_children("*", "MeshInstance3D", true, false):
		var mi := part as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var orig: Material = mi.mesh.surface_get_material(i)
			var mname := orig.resource_name if orig != null else ""
			if cache.has(mname):
				mi.set_surface_override_material(i, cache[mname])
			else:
				mi.set_surface_override_material(i, fallback)


func _hall_piece(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	piece.mesh = box
	piece.material_override = mat
	piece.position = pos
	parent.add_child(piece)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c in node.get_children():
		var found := _find_animation_player(c)
		if found != null:
			return found
	return null
