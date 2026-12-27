extends SceneTree

func _initialize() -> void:
	call_deferred("check_opening")

func check_opening() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var path := "res://docs/evidence/villager_start/opening.png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var error := frame.save_png(path)
	var stocks := current_scene.get_node("HUD/HUDRoot/StocksPanel/StocksLabel") as Label
	var entities := current_scene.get_node("Entities") as EntityViewManager
	var variants := {}
	var visible_count := 0
	for view in entities.get_children():
		if view.visible:
			visible_count += 1
			if view.name.ends_with("_worker"):
				var model := view.get_child(0)
				assert(model.scene_file_path.begins_with("res://assets/models/character/"))
				var ap := model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
				for clip in ["Idle","Walk","Run","Gather","Chop","Mine","CarryWood","CarryStone","Build","Farm","Fishing","Death"]:
					assert(ap.has_animation(clip))
				variants[model.scene_file_path] = true
	print("Distinct villagers ",variants.size())
	var rig := current_scene.get_node("CameraRig") as CameraRig
	rig.focus_point(current_scene.campfire_positions[1])
	rig.zoom(12)
	for i in 85:
		current_scene.step_tick()
	for i in 16: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/evidence/villager_start/camp.png")
	print("Opening views: ", entities.view_count(), ", visible: ", visible_count)
	quit(0 if error == OK and stocks.text.contains("Wood") and entities.view_count() == 22 and visible_count == 11 and variants.size() == 10 else 1)
