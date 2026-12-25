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
	var path := "res://docs/evidence/phase_49/opening.png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var error := frame.save_png(path)
	var stocks := current_scene.get_node("HUD/HUDRoot/StocksPanel/StocksLabel") as Label
	var entities := current_scene.get_node("Entities") as EntityViewManager
	var visible_count := 0
	for view in entities.get_children():
		if view.visible:
			visible_count += 1
	print("Opening views: ", entities.view_count(), ", visible: ", visible_count)
	quit(0 if error == OK and stocks.text.contains("Wood") and entities.view_count() == 14 and visible_count == 7 else 1)
