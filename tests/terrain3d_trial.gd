extends SceneTree

# Isolated CPU heightfield -> native terrain round trip. No live map or save edits.
const SIZE := 128
const SOURCE := "res://addons/terrain_texture_browser/samples/"
var terrain: Terrain3D

func _initialize() -> void:
	call_deferred("run_trial")

func create_surface() -> Terrain3D:
	var surface := Terrain3D.new()
	surface.free_editor_textures = false
	root.add_child(surface)
	surface.collision.mode = Terrain3DCollision.FULL_GAME
	surface.region_size = Terrain3D.SIZE_128
	surface.material.world_background = Terrain3DMaterial.NONE
	surface.material.auto_shader_enabled = false
	for name in ["Grass1","Dirt2","Rocks6"]:
		var layer := Terrain3DTextureAsset.new()
		layer.name = name
		layer.albedo_texture = load(SOURCE + name + "_albedo_height.png")
		layer.normal_texture = load(SOURCE + name + "_normal_rough.png")
		surface.assets.set_texture_asset(["Grass1","Dirt2","Rocks6"].find(name),layer)
	return surface

func run_trial() -> void:
	var layout := TwinFordsGenerator.generate(41)
	var grid: NavGrid = layout.grid
	var ford := grid.cell_to_world(layout.ford_north)
	var offset := Vector3(floorf(ford.x)-64,0,floorf(ford.z)-64)
	var heights := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RF)
	var controls := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RF)
	var layers := PackedFloat32Array([0,0,0])
	for i in 3:
		layers[i] = PackedInt32Array([i << 27]).to_byte_array().decode_float(0)
	for z in SIZE:
		for x in SIZE:
			var wx := offset.x+x
			var wz := offset.z+z
			var h := WorldMacroAdapter.get_terrain_height(wx,wz)
			heights.set_pixel(x,z,Color(h,0,0))
			var id := 1 if WorldMacroAdapter.road_dist(wx,wz) < 2.5 else 0
			if WorldMacroAdapter.river_dist(wx,wz) < 12 or Vector2(x,z).distance_to(Vector2(29,32)) < 6:
				id = 2
			controls.set_pixel(x,z,Color(layers[id],0,0))
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(64,64,111)
	camera.look_at(Vector3(64,0,63))
	camera.current = true
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-50,-30,0)
	sun.shadow_enabled = true
	terrain = create_surface()
	terrain.data.import_images([heights,controls,null],Vector3.ZERO,0.0,1.0)
	var folder := "user://terrain_trial_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	terrain.data.save_directory(folder)
	terrain.free()
	terrain = create_surface()
	terrain.data.load_directory(folder)
	var mine := (load("res://assets/models/resources/quaternius_map_v1/Mine.glb") as PackedScene).instantiate() as Node3D
	root.add_child(mine)
	mine.position = Vector3(29,heights.get_pixel(29,32).r,32)
	mine.scale = Vector3.ONE*4
	var water := MeshInstance3D.new()
	water.mesh = PlaneMesh.new()
	water.mesh.size = Vector2(128,128)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#46848e")
	water.material_override = mat
	water.position = Vector3(64,-0.52,64)
	root.add_child(water)
	for i in 24:
		await physics_frame
	var error := 0.0
	var hits := 0
	for z in range(4,124,4):
		for x in range(4,124,4):
			var pos := Vector3(x,0,z)
			var h := terrain.data.get_height(pos)
			if not is_finite(h):
				quit(2)
				return
			error = maxf(error,absf(h-heights.get_pixel(x,z).r))
			var ray := PhysicsRayQueryParameters3D.create(pos+Vector3.UP*40,pos-Vector3.UP*40)
			var hit := root.world_3d.direct_space_state.intersect_ray(ray)
			if hit.has("position") and absf(hit.position.y-h)<0.1:
				hits += 1
	print("Loaded height error ",error," collision matches ",hits,"/900, rock layer ",(terrain.data.get_control(Vector3(29,0,32)) >> 27))
	await RenderingServer.frame_post_draw
	var path := "res://docs/evidence/map_update_v1/expansion/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var saved := root.get_texture().get_image().save_png(path+"trial.png")
	quit(0 if saved == OK and error < 0.1 and hits == 900 and (terrain.data.get_control(Vector3(29,0,32)) >> 27) == 2 else 1)
