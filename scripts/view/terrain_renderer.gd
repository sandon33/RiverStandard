class_name TerrainRenderer
extends Node3D

## Renders the 192x192 m Twin Fords terrain: matte grass ground, river channel,
## sandy ford crossings, River Standard markers, and 60 mirrored resource nodes.
## Resource meshes are tagged placeholder geometry until replaced by Blender GLBs.

var _match: MatchController
var _built_root: Node3D


func _ready() -> void:
	_match = get_node_or_null("..") as MatchController
	if _match != null:
		_match.match_initialized.connect(_on_match_initialized)
		if not _match.map_data.is_empty():
			rebuild(_match.map_data)


func _on_match_initialized(data: Dictionary) -> void:
	rebuild(data)


func rebuild(data: Dictionary) -> void:
	if _built_root != null:
		_built_root.queue_free()
		_built_root = null
	if data.is_empty():
		return

	var grid: NavGrid = data["grid"]
	_built_root = Node3D.new()
	_built_root.name = "GeneratedTerrain"
	add_child(_built_root)

	var map_w := float(grid.width) * NavGrid.CELL_SIZE_M   # 192 m
	var map_h := float(grid.height) * NavGrid.CELL_SIZE_M  # 192 m

	# 1. Matte sun-baked grass ground plane
	var ground := MeshInstance3D.new()
	ground.name = "GrassGround"
	var pmesh := PlaneMesh.new()
	pmesh.size = Vector2(map_w, map_h)
	ground.mesh = pmesh
	ground.position = Vector3(map_w * 0.5, -0.02, map_h * 0.5)
	var gmat := ShaderMaterial.new()
	gmat.shader = preload("res://shaders/meadow.gdshader")
	for side in ["west", "east"]:
		var center := grid.cell_to_world(data["hall_" + side])
		gmat.set_shader_parameter(side, Vector2(center.x, center.z))
	ground.material_override = gmat
	_built_root.add_child(ground)

	# 2. River channel (cols 45..50 -> X from 90 m to 102 m, width 12 m)
	var river := MeshInstance3D.new()
	river.name = "RiverWater"
	var rmesh := BoxMesh.new()
	rmesh.size = Vector2(12.0, map_h).x * Vector3(1, 0, 0) + Vector3(0.0, 0.08, map_h)
	river.mesh = rmesh
	river.position = Vector3(96.0, 0.01, map_h * 0.5)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.27, 0.43, 0.45, 1.0) # #446D74 muted river water
	rmat.roughness = 0.35
	river.material_override = rmat
	_built_root.add_child(river)

	# 3. Sandy-ochre ford crossing slabs (rows 24..29 and 66..71)
	var ford_mat := StandardMaterial3D.new()
	ford_mat.albedo_color = Color(0.76, 0.66, 0.46, 1.0)
	ford_mat.roughness = 0.92
	for fy_pair in [[24, 29], [66, 71]]:
		var y_min := float(fy_pair[0]) * NavGrid.CELL_SIZE_M
		var y_max := float(fy_pair[1] + 1) * NavGrid.CELL_SIZE_M
		var slab := MeshInstance3D.new()
		slab.name = "FordCrossing_%d" % int(fy_pair[0])
		var smesh := BoxMesh.new()
		smesh.size = Vector3(13.6, 0.14, y_max - y_min)
		slab.mesh = smesh
		slab.position = Vector3(96.0, 0.04, (y_min + y_max) * 0.5)
		slab.material_override = ford_mat
		_built_root.add_child(slab)

	# 4. River Standard crossing site markers
	var std_mat := StandardMaterial3D.new()
	std_mat.albedo_color = Color(0.82, 0.72, 0.38, 1.0)
	std_mat.roughness = 0.75
	for i in range((data.get("standards", []) as Array).size()):
		var sc: Vector2i = data["standards"][i]
		var marker := MeshInstance3D.new()
		marker.name = "StandardSite_%d" % (i + 1)
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.75
		cyl.bottom_radius = 1.0
		cyl.height = 0.24
		marker.mesh = cyl
		marker.position = grid.cell_to_world(sc) + Vector3(0.0, 0.12, 0.0)
		marker.material_override = std_mat
		_built_root.add_child(marker)

	# 5. All 60 mirrored resource nodes (tagged placeholder geometry)
	var mat_trunk := StandardMaterial3D.new(); mat_trunk.albedo_color = Color(0.42, 0.29, 0.18); mat_trunk.roughness = 0.95
	var mat_leaf := StandardMaterial3D.new(); mat_leaf.albedo_color = Color(0.24, 0.42, 0.22); mat_leaf.roughness = 0.92
	var mat_bush := StandardMaterial3D.new(); mat_bush.albedo_color = Color(0.28, 0.48, 0.26); mat_bush.roughness = 0.92
	var mat_berry := StandardMaterial3D.new(); mat_berry.albedo_color = Color(0.68, 0.22, 0.22); mat_berry.roughness = 0.8
	var mat_stone := StandardMaterial3D.new(); mat_stone.albedo_color = Color(0.54, 0.54, 0.52); mat_stone.roughness = 0.95
	var mat_gold := StandardMaterial3D.new(); mat_gold.albedo_color = Color(0.84, 0.68, 0.24); mat_gold.roughness = 0.55; mat_gold.metallic = 0.35

	var res_container := Node3D.new()
	res_container.name = "Resources"
	_built_root.add_child(res_container)

	var idx := 0
	var tree_variants: Array[PackedScene] = []
	for tp in [
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-01-1-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-02-1-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-03-1-mesh.tscn",
	]:
		var s := load(tp) as PackedScene
		if s != null:
			tree_variants.append(s)
	var tree_glb := load("res://assets/models/resources/R01_tree.glb") as PackedScene
	var bush_scene := load("res://addons/shapespark-low-poly-exterior-plants/meshes/bush-02-mesh.tscn") as PackedScene
	var grass_scene := load("res://addons/shapespark-low-poly-exterior-plants/meshes/grass-01-mesh.tscn") as PackedScene
	var clover_scene := load("res://addons/shapespark-low-poly-exterior-plants/meshes/clover-01-mesh.tscn") as PackedScene
	for r in data.get("resources", []):
		var kind: StringName = r["kind"]
		var cell: Vector2i = r["cell"]
		var wpos := grid.cell_to_world(cell)
		var node := Node3D.new()
		node.name = "Res_%s_%d" % [String(kind), idx]
		node.position = wpos
		node.set_meta("placeholder", kind == &"stone" or kind == &"gold")

		if kind == &"wood":
			node.rotation.y = float(idx) * 2.4
			node.scale = Vector3.ONE * (0.89 + 0.07 * (idx % 6))
			if not tree_variants.is_empty():
				var tv := tree_variants[idx % tree_variants.size()].instantiate() as Node3D
				tv.scale = Vector3(0.65, 0.65, 0.65)
				node.add_child(tv)
			elif tree_glb != null:
				node.add_child(tree_glb.instantiate())
			else:
				var trunk := MeshInstance3D.new()
				var tm := CylinderMesh.new(); tm.top_radius = 0.18; tm.bottom_radius = 0.26; tm.height = 1.8
				trunk.mesh = tm; trunk.position = Vector3(0, 0.9, 0); trunk.material_override = mat_trunk
				node.add_child(trunk)
				var crown := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 0.1; cm.bottom_radius = 1.15; cm.height = 2.6; cm.radial_segments = 8
				crown.mesh = cm; crown.position = Vector3(0, 2.7, 0); crown.material_override = mat_leaf
				node.add_child(crown)
		elif kind == &"food":
			if bush_scene != null:
				var bv := bush_scene.instantiate() as Node3D
				bv.scale = Vector3(0.9, 0.9, 0.9)
				bv.rotation_degrees = Vector3(0, float((idx * 41) % 360), 0)
				node.add_child(bv)
			else:
				var bush := MeshInstance3D.new()
				var bm := SphereMesh.new(); bm.radius = 0.72; bm.height = 1.0
				bush.mesh = bm; bush.position = Vector3(0, 0.45, 0); bush.material_override = mat_bush
				node.add_child(bush)
			for off in [Vector3(0.32, 0.75, 0.22), Vector3(-0.28, 0.68, -0.25), Vector3(0.05, 0.85, -0.18)]:
				var dot := MeshInstance3D.new()
				var dm := SphereMesh.new(); dm.radius = 0.13; dm.height = 0.26
				dot.mesh = dm; dot.position = off; dot.material_override = mat_berry
				node.add_child(dot)
		elif kind == &"stone":
			var rock := MeshInstance3D.new()
			var rm := BoxMesh.new(); rm.size = Vector3(1.5, 0.95, 1.3)
			rock.mesh = rm; rock.position = Vector3(0, 0.45, 0); rock.rotation_degrees = Vector3(0, 22, 0); rock.material_override = mat_stone
			node.add_child(rock)
		elif kind == &"gold":
			var ore := MeshInstance3D.new()
			var om := BoxMesh.new(); om.size = Vector3(1.4, 1.05, 1.4)
			ore.mesh = om; ore.position = Vector3(0, 0.5, 0); ore.rotation_degrees = Vector3(0, 38, 0); ore.material_override = mat_gold
			node.add_child(ore)

		res_container.add_child(node)
		idx += 1

	# 6. Scatter subtle non-blocking grass & clover tufts around home clearings (CC0 Shapespark)
	if grass_scene != null or clover_scene != null:
		var flora_rng := RandomNumberGenerator.new()
		flora_rng.seed = int(data.get("seed", 41)) + 901
		var flora_root := Node3D.new()
		flora_root.name = "DecorativeFlora"
		_built_root.add_child(flora_root)
		var bank_centers: Array[Vector3] = [Vector3(33.0, 0.0, 97.0), Vector3(161.0, 0.0, 97.0)]
		for bank_center in bank_centers:
			for fi in range(28):
				var fx: float = bank_center.x + flora_rng.randf_range(-18.0, 18.0)
				var fz: float = bank_center.z + flora_rng.randf_range(-18.0, 18.0)
				if absf(fx - bank_center.x) < 6.0 and absf(fz - bank_center.z) < 6.0:
					continue
				var pick := grass_scene if (fi % 2 == 0 and grass_scene != null) else clover_scene
				if pick == null:
					continue
				var tuft := pick.instantiate() as Node3D
				tuft.position = Vector3(fx, 0.0, fz)
				tuft.rotation_degrees = Vector3(0, flora_rng.randf_range(0.0, 360.0), 0)
				var sc := flora_rng.randf_range(0.55, 0.95)
				tuft.scale = Vector3(sc, sc, sc)
				flora_root.add_child(tuft)
