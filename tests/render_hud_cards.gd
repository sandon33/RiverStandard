extends SceneTree

# Render UI illustrations offline from the local KayKit set.
func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(192,192)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var cam := Camera3D.new()
	v.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = .72
	cam.environment = env
	var sun := DirectionalLight3D.new()
	v.add_child(sun)
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	var models := {"house":"home_A","depot":"lumbermill","yard":"barracks","plot":"windmill","stable":"home_B","tower":"tower_A","workshop":"blacksmith"}
	for key in models:
		var model := load("res://assets/models/buildings/kaykit_medieval/blue/building_%s_blue.gltf"%models[key]).instantiate() as Node3D
		v.add_child(model)
		var bounds := AABB()
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			bounds = bounds.merge(box) if bounds.has_volume() else box
		var target := bounds.get_center()
		cam.position = target + Vector3(6,5,9).normalized()*bounds.size.length()*2
		cam.look_at(target)
		var frame := cam.global_transform.affine_inverse()*bounds
		cam.size = maxf(frame.size.x,frame.size.y)*.98
		for i in 4: await RenderingServer.frame_post_draw
		var img := v.get_texture().get_image()
		img.generate_mipmaps()
		var tex := ImageTexture.create_from_image(img)
		if ResourceSaver.save(tex,"res://assets/ui/icons/buildings/card_%s.res"%key,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		model.free()
	quit()
