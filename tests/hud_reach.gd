extends Node

const OUT := "res://docs/evidence/hud_reach/"
var hud
var ok := true

func shot(id: String) -> void:
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic := get_viewport().get_texture().get_image()
	ok = pic.save_png(OUT+id+".png")==OK and ok

func click(widget: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = widget.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event,true)
		await get_tree().process_frame

func _ready() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280,720)
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var m := preload("res://scenes/Match.tscn").instantiate() as MatchController
	add_child(m)
	hud = m.get_node("HUD/HUDRoot")
	await shot("small")
	print("Window ",get_window().size)
	get_window().mode = Window.MODE_MAXIMIZED
	await shot("default")
	for c in hud.get_children():
		if c.visible: print(c.name,c.get_global_rect())
	await click(hud.get_node("Toolbar/Build"))
	await shot("build")
	ok = ok and hud.tray.visible and hud.cards.size()==7
	await click(hud.filters.shield)
	ok = ok and hud.cards.tower.visible and not hud.cards.house.visible
	await click(hud.filters.all)
	await click(hud.cards.house)
	ok = ok and m.get_node("MatchInput").pending_build_id == &"house"
	m.get_node("MatchInput").cancel_placement()
	hud._status_toast_timer = 0
	await click(hud.get_node("Menu"))
	await shot("popup")
	await click(hud.menu_rows.get_node("Settings"))
	ok = ok and hud.settings_rows.is_visible_in_tree()
	await shot("settings")
	await click(hud.settings_rows.get_node("Back"))
	await click(hud.menu_rows.get_node("Quit"))
	ok = ok and hud.confirm_rows.is_visible_in_tree()
	await click(hud.confirm_rows.get_node("Cancel"))
	await click(hud.menu_rows.get_node("Pause"))
	ok = ok and m.paused and hud.pause_overlay.visible
	await click(hud.get_node("PauseOverlay/VBox/ResumeBtn"))
	await click(hud.get_node("MinimapPanel/MinimapView"))
	var focus: Vector3 = m.get_node("CameraRig").position
	ok = ok and absf(focus.x-384)<1 and absf(focus.z-384)<1
	print("Map center ",focus)
	print("HUD PASS ",ok and not m.paused)
	get_tree().quit(0 if ok and not m.paused else 1)
