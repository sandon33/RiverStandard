extends SceneTree

## Verifies all 7 buildable structures (house, depot, plot, yard, tower, stable, workshop)
## place cleanly with real KayKit 3D models (zero white placeholder boxes!).

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/Match.tscn")
	var m: MatchController = packed.instantiate() as MatchController
	root.add_child(m)
	await process_frame
	await process_frame

	# Grant test resources so all 7 building types can be placed side-by-side
	m.economy.init_player_stock(1, 500, 1000, 500, 500)

	var hall_pos: Vector3 = m.state.entities[m.hall_ids[1]]["position"]
	var types: Array[StringName] = [&"house", &"depot", &"plot", &"yard", &"tower", &"stable", &"workshop"]
	var offsets := [
		Vector3(-18.0, 0.0, 2.0),
		Vector3(-11.0, 0.0, 2.0),
		Vector3(11.0, 0.0, 2.0),
		Vector3(18.0, 0.0, 2.0),
		Vector3(-14.0, 0.0, -8.0),
		Vector3(14.0, 0.0, -8.0),
		Vector3(0.0, 0.0, -11.0),
	]

	var placed_ok := 0
	for i in range(types.size()):
		var bdef := m.definitions.get_building(types[i])
		var target_w: Vector3 = hall_pos + offsets[i]
		var cell := m.grid.world_to_cell(target_w)
		var site := Vector2i(cell.x - int(bdef.footprint.x / 2), cell.y - int(bdef.footprint.y / 2))
		var res := m.issue_build(1, types[i], site)
		if bool(res.get("placed", false)):
			placed_ok += 1
			print("PLACED: ", types[i], " id=", res.get("building_id"))
		else:
			printerr("FAILED TO PLACE: ", types[i], " reason=", res.get("reason"))

	# Verify zero placeholder BoxMesh nodes inside EntityViewManager
	var ev := m.find_child("Entity*", true, false) as Node
	if ev == null:
		ev = m
	var placeholders := 0
	for child in ev.find_children("*", "MeshInstance3D", true, false):
		if child.has_meta("placeholder") and bool(child.get_meta("placeholder")):
			placeholders += 1
			printerr("PLACEHOLDER FOUND: ", child.get_path())

	var rig := m.get_node("CameraRig") as CameraRig
	rig.focus_point(hall_pos + Vector3(0.0, 0.0, -1.0))
	rig.height_m = 36.0
	rig._apply_transform()

	for _i in range(6):
		await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path("res://docs/evidence/hud_reach/all_7_buildings.png"))
		print("SAVED: docs/evidence/hud_reach/all_7_buildings.png")

	print("RESULT: placed=%d/7 placeholders=%d" % [placed_ok, placeholders])
	m.queue_free()
	quit(0 if (placed_ok == 7 and placeholders == 0) else 1)
