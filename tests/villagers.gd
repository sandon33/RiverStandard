extends SceneTree
const BASE = "res://assets/models/character/"
func _initialize():
	call_deferred("test")
func test():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1200,650)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.position=Vector3(0,2.35,9)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=5.38
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b8afa5")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.72
	cam.environment=env
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-38,-40,0)
	sun.light_energy=1.7
	var players=[]
	for file in DirAccess.get_files_at(BASE):
		if not file.ends_with(".glb"): continue
		var doc=GLTFDocument.new()
		var state=GLTFState.new()
		assert(doc.append_from_file(BASE+file,state)==OK)
		var model=doc.generate_scene(state)
		root.add_child(model)
		var rig=model.find_children("*","Skeleton3D",true,false)[0]
		var player=model.find_children("*","AnimationPlayer",true,false)[0]
		print(file," ",rig.get_bone_count()," ",player.get_animation_list())
		model.position=Vector3((players.size()%5-2)*1.56,2.53 if file.begins_with("M") else 0,0)
		players.append(player)
	assert(players.size()==10)
	for clip in ["Idle","Walk","Run","Gather","Chop","Mine","CarryWood","CarryStone","Build","Farm","Fishing","Death"]:
		for player in players:
			player.get_parent().rotation.y = .95 if clip in ["Farm","Fishing","Build","Death"] else 0.0
			assert(player.has_animation(clip))
			player.play(clip)
			player.seek(player.current_animation_length*(.97 if clip=='Death' else .24 if clip in ['Walk','Run'] else .52),true)
			player.pause()
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://docs/evidence/villagers/"+clip+".png")
	print("PASS 10 rigs x 12 clips")
	quit()
