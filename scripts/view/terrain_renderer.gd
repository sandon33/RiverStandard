class_name TerrainRenderer
extends Node3D

## MapUpdateV1 Coastal Valley Terrain Renderer (768x768 m playable / 988x988 m vista).
## Builds a multi-layer PBR heightfield mesh using all 8 bundled PBR sets from
## addons/terrain_texture_browser/samples/, winding river + coastal ocean water,
## jagged mountain backdrop peaks, wooden pier + medieval ships, 5 distinct mine sites
## (Copper, Iron, Stone, Gold, Sulfur), 3-4x denser tall forests, and meadow grass tufts.

const VISTA_MIN_M: float = -64.0
const VISTA_MAX_M: float = WorldMacroAdapter.PLAYABLE_SIZE_M - VISTA_MIN_M
const MESH_DIVS: int = 448
const WATER_LEVEL_Y: float = -0.52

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

	var resources: Array = data.get("resources", [])
	var mine_positions: Array[Vector2] = []
	for r in resources:
		var rk: StringName = r["kind"]
		if rk == &"stone" or rk == &"gold" or rk == &"copper" or rk == &"iron" or rk == &"sulfur":
			var wp := grid.cell_to_world(r["cell"])
			mine_positions.append(Vector2(wp.x, wp.z))

	# 1. Multi-layer PBR Heightfield Terrain Mesh (with coastal bay + mountain rim)
	_build_terrain_mesh(mine_positions)

	# 2. Animated Coastal Ocean & Winding River Water Plane
	_build_water_plane()

	# 3. River Standard crossing site markers (seated flush on terrain)
	_build_standard_markers(grid, data.get("standards", []))

	# 4. Gatherable resources & all 5 distinct mine sites
	_build_resources_and_mines(grid, resources)

	# 5. Scenic tall forest backdrop, boulders, mountain peaks, pier & medieval ships
	_build_scenic_vista(grid, data)

	# 6. High-performance MultiMesh meadow grass tufts
	_build_meadow_grass(grid, mine_positions)
	_build_scree()


func _build_terrain_mesh(mine_positions: Array[Vector2]) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var span := VISTA_MAX_M - VISTA_MIN_M
	var step := span / float(MESH_DIVS)
	var stride := MESH_DIVS + 1
	var heights := PackedFloat32Array()
	heights.resize(stride * stride)

	for gz in range(stride):
		var wz := VISTA_MIN_M + float(gz) * step
		for gx in range(stride):
			var wx := VISTA_MIN_M + float(gx) * step
			heights[gz * stride + gx] = WorldMacroAdapter.get_terrain_height(wx, wz)

	var splat_noise := FastNoiseLite.new()
	splat_noise.seed = 777
	splat_noise.frequency = 0.024

	# Share border vertices. Compute material weights once per sample.
	for gz in range(stride):
		for gx in range(stride):
			var c := Vector2i(gx,gz)
			var wx := VISTA_MIN_M + float(c.x) * step
			var wz := VISTA_MIN_M + float(c.y) * step
			var wy := heights[c.y * stride + c.x]

			# Compute smooth central-difference normal
			var hx_m := heights[c.y * stride + maxi(0, c.x - 1)]
			var hx_p := heights[c.y * stride + mini(MESH_DIVS, c.x + 1)]
			var hz_m := heights[maxi(0, c.y - 1) * stride + c.x]
			var hz_p := heights[mini(MESH_DIVS, c.y + 1) * stride + c.x]
			var nrm := Vector3(hx_m - hx_p, 2.0 * step, hz_m - hz_p).normalized()

			# Vertex COLOR splat channels: R=road, G=sand/shore, B=mine pad, A=forest moss
			var rd := WorldMacroAdapter.road_dist(wx, wz)
			var r_road := 1.0 - smoothstep(0.65, 2.6, rd)
			if WorldMacroAdapter.river_dist(wx, wz) < WorldMacroAdapter.RIVER_HALF_WIDTH_M + 1.5 and not WorldMacroAdapter.is_in_ford(wx, wz):
				r_road = 0.0

			var r_dist := WorldMacroAdapter.river_dist(wx, wz)
			var g_sand := 1.0 - smoothstep(WorldMacroAdapter.RIVER_HALF_WIDTH_M - 1.0, WorldMacroAdapter.RIVER_HALF_WIDTH_M + 7.5, r_dist)
			var edge := WorldMacroAdapter.coast_x(wz)
			if wx < edge + 10.0:
				g_sand = maxf(g_sand, 1.0 - smoothstep(edge + 1.0, edge + 9.0, wx))
			if WorldMacroAdapter.is_in_ford(wx, wz):
				g_sand = 1.0

			var b_mine := 0.0
			var p2 := Vector2(wx, wz)
			for mp in mine_positions:
				var md := p2.distance_to(mp)
				if md < 12.0:
					b_mine = maxf(b_mine, 1.0 - smoothstep(3.5, 11.5, md))

			var vivi_m := WorldMacroAdapter.get_vivi_moisture(wx, wz)
			var a_moss := clampf(smoothstep(-0.08, 0.35, splat_noise.get_noise_2d(wx, wz)) * 0.65 + vivi_m * 0.45, 0.0, 1.0)
			if r_road > 0.3 or g_sand > 0.5:
				a_moss *= 0.2

			st.set_color(Color(r_road, g_sand, b_mine, a_moss))
			st.set_normal(nrm)
			st.set_uv(Vector2(wx * 0.05, wz * 0.05))
			st.add_vertex(Vector3(wx, wy, wz))

	for z in MESH_DIVS:
		for x in MESH_DIVS:
			var i := z * stride + x
			st.add_index(i)
			st.add_index(i+1)
			st.add_index(i+stride+1)
			st.add_index(i)
			st.add_index(i+stride+1)
			st.add_index(i+stride)

	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "CoastalTerrainMesh"
	mi.mesh = mesh

	var sh := load("res://shaders/coastal_terrain.gdshader") as Shader
	if sh != null:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		var tex_root := "res://addons/terrain_texture_browser/samples/"
		mat.set_shader_parameter("tex_grass1", load(tex_root + "Grass1_albedo_height.png"))
		mat.set_shader_parameter("tex_grass3", load(tex_root + "Grass3_albedo_height.png"))
		mat.set_shader_parameter("tex_ground1", load(tex_root + "Ground1_albedo_height.png"))
		mat.set_shader_parameter("tex_ground5", load(tex_root + "Ground5_albedo_height.png"))
		mat.set_shader_parameter("tex_dirt2", load(tex_root + "Dirt2_albedo_height.png"))
		mat.set_shader_parameter("tex_sand1", load(tex_root + "Sand1_albedo_height.png"))
		mat.set_shader_parameter("tex_rocks3", load(tex_root + "Rocks3_albedo_height.png"))
		mat.set_shader_parameter("tex_rocks6", load(tex_root + "Rocks6_albedo_height.png"))
		mat.set_shader_parameter("nrm_grass1", load(tex_root + "Grass1_normal_rough.png"))
		mat.set_shader_parameter("nrm_dirt2", load(tex_root + "Dirt2_normal_rough.png"))
		mat.set_shader_parameter("nrm_rocks6", load(tex_root + "Rocks6_normal_rough.png"))
		mi.material_override = mat

	_built_root.add_child(mi)


func _build_water_plane() -> void:
	var span := VISTA_MAX_M - VISTA_MIN_M + 260.0
	var pm := PlaneMesh.new()
	pm.size = Vector2(span, span)
	pm.subdivide_width = 72
	pm.subdivide_depth = 72
	var water := MeshInstance3D.new()
	water.name = "CoastalWater"
	water.mesh = pm
	water.position = Vector3((VISTA_MIN_M + VISTA_MAX_M) * 0.5 - 60.0, WATER_LEVEL_Y, (VISTA_MIN_M + VISTA_MAX_M) * 0.5)
	var wsh := load("res://shaders/coastal_water.gdshader") as Shader
	if wsh != null:
		var wmat := ShaderMaterial.new()
		wmat.shader = wsh
		water.material_override = wmat
	_built_root.add_child(water)


func _build_standard_markers(grid: NavGrid, stds: Array) -> void:
	var std_mat := StandardMaterial3D.new()
	std_mat.albedo_color = Color(0.84, 0.72, 0.36, 1.0)
	std_mat.roughness = 0.65
	for i in range(stds.size()):
		var sc: Vector2i = stds[i]
		var wp := grid.cell_to_world(sc)
		wp.y = WorldMacroAdapter.get_terrain_height(wp.x, wp.z)
		var marker := MeshInstance3D.new()
		marker.name = "StandardSite_%d" % (i + 1)
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.85
		cyl.bottom_radius = 1.15
		cyl.height = 0.28
		marker.mesh = cyl
		marker.position = wp + Vector3(0.0, 0.12, 0.0)
		marker.material_override = std_mat
		_built_root.add_child(marker)


func _build_resources_and_mines(grid: NavGrid, resources: Array) -> void:
	var res_container := Node3D.new()
	res_container.name = "Resources"
	_built_root.add_child(res_container)

	var q_root := "res://assets/models/resources/quaternius_map_v1/"
	var mine_scene := load(q_root + "Mine.glb") as PackedScene
	var gold1 := load(q_root + "Resource_Gold_1.glb") as PackedScene
	var gold2 := load(q_root + "Resource_Gold_2.glb") as PackedScene
	var rock1 := load(q_root + "Resource_Rock_1.glb") as PackedScene
	var rock2 := load(q_root + "Resource_Rock_2.glb") as PackedScene
	var rock_grp := load(q_root + "Rock_Group.glb") as PackedScene
	var bush_scene := load("res://addons/shapespark-low-poly-exterior-plants/meshes/bush-02-mesh.tscn") as PackedScene
	# Detailed realistic leafy multi-branch trees ONLY (zero low-poly cone/sphere trees!)
	var detailed_trees: Array[PackedScene] = []
	for tp in [
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-01-1-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-01-2-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-01-3-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-02-1-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-02-2-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-02-3-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-03-1-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-03-2-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-03-3-mesh.tscn",
	]:
		var s := load(tp) as PackedScene
		if s != null:
			detailed_trees.append(s)

	var mat_copper := _make_ore_mat(Color(0.76, 0.42, 0.24), Color(0.24, 0.62, 0.48), 0.45, 0.35)
	var mat_iron := _make_ore_mat(Color(0.32, 0.33, 0.36), Color(0.58, 0.26, 0.14), 0.62, 0.25)
	var mat_stone := _make_ore_mat(Color(0.68, 0.67, 0.63), Color(0.56, 0.55, 0.52), 0.88, 0.05)
	var mat_gold := _make_ore_mat(Color(0.92, 0.74, 0.22), Color(0.85, 0.62, 0.14), 0.32, 0.78)
	var mat_sulfur := _make_ore_mat(Color(0.90, 0.82, 0.18), Color(0.78, 0.64, 0.08), 0.52, 0.35)

	var idx := 0
	for r in resources:
		var kind: StringName = r["kind"]
		var cell: Vector2i = r["cell"]
		var wp := grid.cell_to_world(cell)
		wp.y = WorldMacroAdapter.get_terrain_height(wp.x, wp.z)
		var node := Node3D.new()
		node.name = "Res_%s_%d" % [String(kind), idx]
		node.position = wp
		node.rotation.y = float((idx * 53) % 360) * PI / 180.0

		if kind == &"wood":
			# Tall realistic leafy multi-branch trees ONLY (no low-poly cone/sphere trees)
			if not detailed_trees.is_empty():
				var ts := detailed_trees[idx % detailed_trees.size()]
				var inst := ts.instantiate() as Node3D
				var sc := 0.54 + 0.095 * float(idx % 4)
				inst.scale = Vector3(sc, sc * 1.18, sc) # tall sunlit canopy
				node.add_child(inst)
		elif r.get("fishery",false):
			node.rotation.y = 0.0
			node.position.y = WATER_LEVEL_Y
			_fish_weir(node)
		elif kind == &"food":
			if bush_scene != null:
				var bv := bush_scene.instantiate() as Node3D
				bv.scale = Vector3(1.15, 1.15, 1.15)
				node.add_child(bv)
			var berry_mat := StandardMaterial3D.new()
			berry_mat.albedo_color = Color(0.76, 0.16, 0.16)
			berry_mat.roughness = 0.65
			for b_i in range(4):
				var bm := MeshInstance3D.new()
				var sp := SphereMesh.new(); sp.radius = 0.13; sp.height = 0.26
				bm.mesh = sp
				var ang := float(b_i) * 1.57 + float(idx) * 0.4
				bm.position = Vector3(cos(ang) * 0.55, 0.58, sin(ang) * 0.55)
				bm.material_override = berry_mat
				node.add_child(bm)
		elif kind == &"stone" or kind == &"gold" or kind == &"copper" or kind == &"iron" or kind == &"sulfur":
			# Build a rich, unmistakable mine-site cluster (shaft entrance + ore boulders + mineral vein glow)
			var ore_mat := mat_stone
			var pad_col := Color(0.60, 0.59, 0.55, 0.55)
			if kind == &"gold":
				ore_mat = mat_gold; pad_col = Color(0.72, 0.58, 0.24, 0.55)
			elif kind == &"copper":
				ore_mat = mat_copper; pad_col = Color(0.58, 0.36, 0.24, 0.55)
			elif kind == &"iron":
				ore_mat = mat_iron; pad_col = Color(0.38, 0.30, 0.28, 0.55)
			elif kind == &"sulfur":
				ore_mat = mat_sulfur; pad_col = Color(0.72, 0.66, 0.18, 0.55)

			var main_scene: PackedScene = rock_grp if rock_grp != null else rock1
			if kind == &"gold" and gold1 != null:
				main_scene = gold1 if (idx % 2 == 0) else gold2
			elif kind == &"iron":
				node.rotation.y = -0.28
				node.add_child(preload("res://scripts/view/iron_portal.gd").new())
				main_scene = null
			elif kind == &"copper" and mine_scene != null:
				main_scene = mine_scene
			elif kind == &"stone" and rock1 != null:
				main_scene = rock1 if (idx % 2 == 0) else rock2
			if main_scene != null:
				var inst := main_scene.instantiate() as Node3D
				inst.scale = Vector3.ONE * (3.0 if main_scene == mine_scene else 3.3)
				node.add_child(inst)
			# Add 3 unmistakable mineral-colored ore crystal/boulder clusters around the mine pad
			for o_i in range(0 if kind == &"iron" else 3):
				var ang := float(o_i) * 2.094 + float(idx) * 0.3
				var crystal := MeshInstance3D.new()
				var cm := SphereMesh.new()
				cm.radius = 0.68
				cm.height = 1.15
				cm.radial_segments = 6
				cm.rings = 4
				crystal.mesh = cm
				crystal.scale = Vector3(1.1, 0.72 + 0.18 * float(o_i % 2), 0.95)
				crystal.position = Vector3(cos(ang) * 2.1, 0.38, sin(ang) * 2.1)
				crystal.rotation = Vector3(0.18, ang, 0.12)
				crystal.material_override = ore_mat
				node.add_child(crystal)
			# Grounded mineral dust disc for instant RTS readability
			var disc := MeshInstance3D.new()
			var dm := CylinderMesh.new()
			dm.top_radius = 3.2; dm.bottom_radius = 3.4; dm.height = 0.08
			disc.mesh = dm
			disc.position = Vector3(0.0, 0.02, 0.0)
			var dmat := StandardMaterial3D.new()
			dmat.albedo_color = pad_col
			dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			dmat.roughness = 0.95
			disc.material_override = dmat
			node.add_child(disc)

		res_container.add_child(node)
		idx += 1


func _build_scenic_vista(grid: NavGrid, data: Dictionary) -> void:
	var vista := Node3D.new()
	vista.name = "ScenicVista"
	_built_root.add_child(vista)

	var q_root := "res://assets/models/resources/quaternius_map_v1/"
	var rock_grp := load(q_root + "Rock_Group.glb") as PackedScene
	var dock_scene := load(q_root + "Dock_FirstAge.glb") as PackedScene
	var ship_scene := load(q_root + "Sail_ship.glb") as PackedScene
	var viking_scene := load(q_root + "Viking_boat.glb") as PackedScene
	var vista_trees: Array[PackedScene] = []
	for tp in [
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-01-1-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-02-1-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-03-1-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-01-4-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-02-4-mesh.tscn",
		"res://addons/shapespark-low-poly-exterior-plants/meshes/tree-03-4-mesh.tscn",
	]:
		var s := load(tp) as PackedScene
		if s != null:
			vista_trees.append(s)

	# 2. Scenic wooden pier/dock & medieval ships on the western coastal ocean bay
	if dock_scene != null:
		var dock := dock_scene.instantiate() as Node3D
		dock.position = Vector3(WorldMacroAdapter.coast_x(375)-1.4, WATER_LEVEL_Y + 0.15, 375.0)
		dock.rotation.y = PI * 0.5
		dock.scale = Vector3.ONE * 2.1
		vista.add_child(dock)
	if ship_scene != null:
		var ship := ship_scene.instantiate() as Node3D
		ship.position = Vector3(WorldMacroAdapter.coast_x(367)-11.0, WATER_LEVEL_Y + 0.15, 367.0)
		ship.rotation.y = 0.35
		ship.scale = Vector3.ONE * 2.4
		vista.add_child(ship)
	if viking_scene != null:
		var vboat := viking_scene.instantiate() as Node3D
		vboat.position = Vector3(WorldMacroAdapter.coast_x(397)-9.0, WATER_LEVEL_Y + 0.1, 397.0)
		vboat.rotation.y = -0.55
		vboat.scale = Vector3.ONE * 1.9
		vista.add_child(vboat)

	# 3. Extra tall pine forests & rocky outcrops framing valley margins & riverbanks
	var rng := RandomNumberGenerator.new()
	rng.seed = 4141
	var hall_w := grid.cell_to_world(data["hall_west"])
	var hall_e := grid.cell_to_world(data["hall_east"])

	if not vista_trees.is_empty():
		# Irregular forest belts leave the western quarry and both crossing lanes clear.
		for grove: Vector3 in [Vector3(135,357,12),Vector3(170,372,7),Vector3(154,407,10),Vector3(213,395,16),Vector3(119,343,9),Vector3(246,360,17),Vector3(604,420,14),Vector3(650,366,17)]:
			for i in 26:
				var p := Vector2(grove.x,grove.y)+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*grove.z
				if WorldMacroAdapter.river_dist(p.x,p.y)<9 or p.x<WorldMacroAdapter.coast_x(p.y)+3 or WorldMacroAdapter.road_dist(p.x,p.y)<3:
					continue
				if p.distance_to(Vector2(144,403)) < 9: continue
				var tree := vista_trees[i%vista_trees.size()].instantiate() as Node3D
				tree.position = Vector3(p.x,WorldMacroAdapter.get_terrain_height(p.x,p.y)-.2,p.y)
				tree.rotation.y = rng.randf()*TAU
				tree.scale = Vector3(.8,1.15,.8)*rng.randf_range(.6,1.46)
				vista.add_child(tree)
		var placed_trees := 0
		for _attempt in range(1600):
			if placed_trees >= 480:
				break
			var wx := rng.randf_range(26.0, WorldMacroAdapter.PLAYABLE_SIZE_M + 11.0)
			var wz := rng.randf_range(-16.0, WorldMacroAdapter.PLAYABLE_SIZE_M + 11.0)
			var p2 := Vector2(wx, wz)
			if p2.distance_to(Vector2(hall_w.x, hall_w.z)) < 28.0:
				continue
			if p2.distance_to(Vector2(hall_e.x, hall_e.z)) < 28.0:
				continue
			if WorldMacroAdapter.river_dist(wx, wz) < WorldMacroAdapter.RIVER_HALF_WIDTH_M + 4.5:
				continue
			if WorldMacroAdapter.road_dist(wx, wz) < 7.5:
				continue
			var wy := WorldMacroAdapter.get_terrain_height(wx, wz)
			if wy < 0.05 or wy > 14.0:
				continue
			var t := vista_trees[placed_trees % vista_trees.size()].instantiate() as Node3D
			t.position = Vector3(wx, wy - 0.15, wz)
			t.rotation.y = rng.randf() * TAU
			var s := rng.randf_range(0.85, 1.38)
			t.scale = Vector3(s, s * 1.22, s)
			vista.add_child(t)
			placed_trees += 1

	if rock_grp != null:
		var placed_rocks := 0
		for _attempt in range(180):
			if placed_rocks >= 42:
				break
			var wx := rng.randf_range(8.0, WorldMacroAdapter.PLAYABLE_SIZE_M + 6.0)
			var wz := rng.randf_range(-12.0, WorldMacroAdapter.PLAYABLE_SIZE_M + 6.0)
			var p2 := Vector2(wx, wz)
			if p2.distance_to(Vector2(hall_w.x, hall_w.z)) < 26.0 or p2.distance_to(Vector2(hall_e.x, hall_e.z)) < 26.0:
				continue
			if WorldMacroAdapter.road_dist(wx, wz) < 6.5:
				continue
			var wy := WorldMacroAdapter.get_terrain_height(wx, wz)
			if wy < -0.45 or wy > 18.0:
				continue
			var rk := rock_grp.instantiate() as Node3D
			rk.position = Vector3(wx, wy - 0.2, wz)
			rk.rotation.y = rng.randf() * TAU
			rk.scale = Vector3.ONE * rng.randf_range(1.1, 2.3)
			vista.add_child(rk)
			placed_rocks += 1


func _build_meadow_grass(grid: NavGrid, mine_positions: Array[Vector2]) -> void:
	var grass_count := 16000
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091

	# Tapered blades share a single instanced clump, with dark roots and sunlit tips.
	var tuft := SurfaceTool.new()
	tuft.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var angle := i*2.4
		var lean := Vector3(cos(angle),0,sin(angle))
		var root := lean * (.035 + .017*i)
		var width := Vector3(-lean.z,0,lean.x)*.038
		tuft.set_normal(Vector3.UP)
		tuft.set_color(Color("#475527"))
		tuft.add_vertex(root-width)
		tuft.add_vertex(root+width)
		tuft.set_color(Color("#d0c966") if i%4==0 else Color("#adba52"))
		tuft.add_vertex(root + lean*.13 + Vector3.UP*(.25+.16*cos(angle*3.0)))
	var blade := tuft.commit()
	var gmat := StandardMaterial3D.new()
	gmat.vertex_color_use_as_albedo = true
	gmat.vertex_color_is_srgb = true
	gmat.roughness = 0.88
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade
	mm.instance_count = grass_count

	var placed := 0
	for _i in range(grass_count * 3):
		if placed >= grass_count:
			break
		var wx := rng.randf_range(107,210) if placed<5100 else rng.randf_range(24.0, WorldMacroAdapter.PLAYABLE_SIZE_M - 24.0)
		var wz := rng.randf_range(328,442) if placed<5100 else rng.randf_range(18.0, WorldMacroAdapter.PLAYABLE_SIZE_M - 18.0)
		if WorldMacroAdapter.river_dist(wx, wz) < WorldMacroAdapter.RIVER_HALF_WIDTH_M + 3.0:
			continue
		if WorldMacroAdapter.road_dist(wx, wz) < 2.4:
			continue
		var near_mine := false
		var p2 := Vector2(wx, wz)
		for mp in mine_positions:
			if p2.distance_to(mp) < 6.0:
				near_mine = true; break
		if near_mine:
			continue
		var wy := WorldMacroAdapter.get_terrain_height(wx, wz)
		if wy < 0.05 or wy > 6.5:
			continue
		var blade_basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.7, 1.4), 1.0))
		mm.set_instance_transform(placed, Transform3D(blade_basis, Vector3(wx, wy - .035, wz)))
		placed += 1
	mm.visible_instance_count = placed

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "MeadowGrassTufts"
	mmi.multimesh = mm
	mmi.material_override = gmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_built_root.add_child(mmi)


static func _make_ore_mat(base_col: Color, emit_col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base_col
	m.roughness = rough
	m.metallic = metal
	m.emission_enabled = true
	m.emission = emit_col
	m.emission_energy_multiplier = 0.22
	return m


func _fish_weir(parent: Node3D) -> void:
	var oak := StandardMaterial3D.new()
	oak.albedo_color = Color("#744727")
	var float_mat := StandardMaterial3D.new()
	float_mat.albedo_color = Color("#f7ba56")
	for i in 5:
		var post := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = .07
		mesh.bottom_radius = .09
		mesh.height = 1.2
		post.mesh = mesh
		post.position = Vector3(sin(i*.8)*.7,.1,i*.6-1.2)
		post.material_override = oak
		parent.add_child(post)
		var buoy := MeshInstance3D.new()
		var cap := SphereMesh.new()
		cap.radius = .16
		cap.height = .28
		buoy.mesh = cap
		buoy.material_override = float_mat
		buoy.position = post.position + Vector3.UP*.62
		parent.add_child(buoy)


func _build_scree() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 891
	var sites := [Vector3(120,397,7),Vector3(144,404,4),Vector3(151,405,3)]
	for ridge: Vector4 in WorldMacroAdapter.PEAKS:
		sites.append(Vector3(ridge.x,ridge.y,ridge.z))
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for site: Vector3 in sites:
		for i in (36 if site.z>10 else 68):
			var a := rng.randf()*TAU
			var r := sqrt(rng.randf())*site.z
			var p := Vector2(site.x+cos(a)*r,site.y+sin(a)*r*.76)
			var scale_m := rng.randf_range(.34,1.48)
			if site.z < 5: scale_m *= 1.38
			if site.z > 10: scale_m *= 1.35
			var b := Basis.from_euler(Vector3(rng.randf(),a,rng.randf())).scaled(Vector3(1.45,1.0,1.06)*scale_m)
			transforms.append(Transform3D(b,Vector3(p.x,WorldMacroAdapter.get_terrain_height(p.x,p.y),p.y)))
			colors.append((Color("#a19583") if site.z==7 else Color("#847b71"))*rng.randf_range(.72,1.16))
	for i in 3100:
		var z := rng.randf_range(302,480)
		var x := WorldMacroAdapter.coast_x(z)+rng.randf_range(-2.0,6.0)
		if i%2 == 0:
			x = WorldMacroAdapter.river_center_x(z)+rng.randf_range(5.0,9.0)*(-1 if i%4==0 else 1)
		var h := WorldMacroAdapter.get_terrain_height(x,z)
		var size_m := .09 + pow(rng.randf(),5)*.67
		transforms.append(Transform3D(Basis(Vector3.UP,x).scaled(Vector3(1.4,.83,1)*size_m),Vector3(x,h,z)))
		colors.append(Color("#817059")*rng.randf_range(.52,1.28))
	# One fractured basalt shape shared by the quarry, ledges and strand.
	var hull := SphereMesh.new()
	hull.radial_segments = 5
	hull.rings = 2
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for point in hull.get_faces():
		var p: Vector3 = point
		p.x += .32*p.y
		p.z += .13*sin(p.x*8.0)
		p.y = clampf(p.y+.14*sin(p.z*10+p.x*7),-.36,.39)
		surface.add_vertex(p)
	surface.generate_normals()
	var rock := surface.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = .96
	rock.surface_set_material(0,material)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = rock
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
		batch.set_instance_color(i,colors[i])
	var out := MultiMeshInstance3D.new()
	out.multimesh = batch
	_built_root.add_child(out)
