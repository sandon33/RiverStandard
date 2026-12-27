extends Node

const OUT := "res://docs/evidence/oyster_reach/"

func _ready() -> void:
	var m := preload("res://scenes/Match.tscn").instantiate() as MatchController
	add_child(m)
	m.set_physics_process(false)
	var rig := m.get_node("CameraRig") as CameraRig
	var controls := m.get_node("MatchInput") as MatchInput
	var miners: Array[int] = []
	for id in m.economy.workers:
		if m.economy.workers[id].owner_id == 1:
			miners.append(id)
	var ok := m.grid.width == 1536 and m.grid.cell_size_m == 0.5
	ok = ok and not m.grid.is_walkable(Vector2i(338,696))
	ok = ok and not m.grid.find_path(m.map_data.west_exit,Vector2i(314,694)).is_empty()
	ok = ok and WorldMacroAdapter.get_terrain_height(157,347)>12.0
	ok = ok and m.map_data.resources.any(func(s): return s.kind == &"stone" and s.cell == Vector2i(240,794))
	rig.focus_point(Vector3(149,0,384))
	rig.zoom(-4)
	await get_tree().process_frame
	var food := m.economy.get_stock(1,&"food")
	for i in 2:
		var sid: int = 1000 + m.map_data.resources.size() - 2 + i
		var pos: Vector3 = m.economy.sources[sid].position
		print("Wading station ",pos)
		ok = ok and m.grid.get_cell_type(m.grid.world_to_cell(pos)) == NavGrid.CellType.FORD
		controls.selected_ids.assign([miners[i]])
		var screen := rig.camera.unproject_position(Vector3(pos.x,-.52,pos.z))
		controls._dispatch_ground_order(screen,&"move")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	ok = image.save_png(OUT+"valley.png") == OK and ok
	for tick in 1400:
		m.step_tick()
		for i in 2:
			var w: Dictionary = m.economy.workers[miners[i]]
			ok = ok and m.grid.is_walkable(m.grid.world_to_cell(w.position))
		if m.economy.get_stock(1,&"food") >= food+20:
			break
	for i in 2:
		var worker: Dictionary = m.economy.workers[miners[i]]
		ok = ok and worker.source_id == 1000 + m.map_data.resources.size() - 2 + i
	var delivered := m.economy.get_stock(1,&"food") - food
	print("Oyster Reach terrain and routes ",ok," food delivered ",delivered)
	get_tree().quit(0 if ok and delivered >= 20 else 1)
