extends SceneTree

## Captures 5 live D3D12 showcase screenshots for MapUpdateV1 under docs/evidence/map_update_v1/.

func _init() -> void:
	call_deferred("_run")


func _save(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	for _i in range(4):
		await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path(path))
		print("SAVED: ", path, " (", img.get_width(), "x", img.get_height(), ")")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/Match.tscn")
	var m: MatchController = packed.instantiate() as MatchController
	root.add_child(m)
	await process_frame
	await process_frame
	for _i in range(25):
		m.step_tick()

	var cam_rig: CameraRig = m.get_node("CameraRig") as CameraRig
	var fog: Node3D = m.get_node_or_null("FogOverlay") as Node3D

	# Verify 4x map size & all 5 mine types exist
	var kinds := {}
	for r in m.map_data.get("resources", []):
		var k: String = String(r["kind"])
		kinds[k] = int(kinds.get(k, 0)) + 1
	print("MAP SIZE: %dx%d cells (%.0fx%.0f m) | RESOURCES: %s" % [
		m.grid.width, m.grid.height,
		float(m.grid.width) * NavGrid.CELL_SIZE_M,
		float(m.grid.height) * NavGrid.CELL_SIZE_M,
		str(kinds),
	])

	# 1. Settlement plaza with Town Hall, campfire, flag, dirt road, grass & PBR ground
	var hall_pos: Vector3 = m.state.entities[m.hall_ids[1]]["position"]
	cam_rig.focus_point(hall_pos + Vector3(0.0, 0.0, 5.0))
	cam_rig.height_m = 30.0
	cam_rig._apply_transform()
	await _save("res://docs/evidence/map_update_v1/01_settlement_plaza.png")

	# Temporarily hide fog-of-war ONLY for scenic vista showcase shots 2-5
	if fog != null:
		fog.visible = false

	# 2. Wide valley overview: winding river + fords + dense tall pine forests
	cam_rig.focus_point(Vector3(192.0, 0.0, 175.0))
	cam_rig.height_m = 82.0
	cam_rig.yaw_rad = 0.0
	cam_rig._apply_transform()
	await _save("res://docs/evidence/map_update_v1/02_valley_river_fords.png")

	# 3. Western coastal bay: ocean water + wooden pier + Viking boat + Sail ship
	cam_rig.focus_point(Vector3(16.0, 0.0, 208.0))
	cam_rig.height_m = 46.0
	cam_rig.yaw_rad = 0.65
	cam_rig._apply_transform()
	await _save("res://docs/evidence/map_update_v1/03_coast_pier_ships.png")

	# 4. Northern jagged mountain peaks & cliff triplanar rock shading
	cam_rig.focus_point(Vector3(175.0, 0.0, 35.0))
	cam_rig.height_m = 66.0
	cam_rig.yaw_rad = 0.12
	cam_rig._apply_transform()
	await _save("res://docs/evidence/map_update_v1/04_mountain_backdrop.png")

	# 5. Mine site showcase (focus on first copper/iron/gold/sulfur site)
	var mine_pos := hall_pos + Vector3(24.0, 0.0, -24.0)
	for r in m.map_data.get("resources", []):
		if r["kind"] == &"copper" or r["kind"] == &"gold":
			var wp := m.grid.cell_to_world(r["cell"])
			if wp.x < 180.0:
				mine_pos = wp
				break
	cam_rig.focus_point(mine_pos)
	cam_rig.height_m = 28.0
	cam_rig.yaw_rad = 0.0
	cam_rig._apply_transform()
	await _save("res://docs/evidence/map_update_v1/05_mine_sites.png")

	if fog != null:
		fog.visible = true
	m.queue_free()
	print("DONE: MapUpdateV1 5-angle capture complete")
	quit(0)
