extends Control

## Circular ornate gold-rimmed Twin Fords minimap matching the RTS HUD layout.
## Draws clipped terrain, meandering river, both fords, forest blobs,
## fog-filtered player/enemy blips, white camera viewport box, and double gold bezel.

var _match: MatchController
var _cam_rig: CameraRig


func _ready() -> void:
	_match = get_node_or_null("../../../..") as MatchController
	_cam_rig = get_node_or_null("../../../../CameraRig") as CameraRig


func _process(_delta: float) -> void:
	queue_redraw()


func _map_to_circle(wx: float, wz: float, map_w: float, map_h: float, center: Vector2, radius: float) -> Vector2:
	var u := (wx / map_w) * 2.0 - 1.0
	var v := (wz / map_h) * 2.0 - 1.0
	return center + Vector2(u * radius, v * radius)


func _draw() -> void:
	var s := size
	var center := s * 0.5
	var radius := minf(s.x, s.y) * 0.5 - 5.0
	if radius <= 8.0:
		return

	# Outer dark espresso bezel + soft shadow rim
	draw_circle(center, radius + 5.0, Color(0.10, 0.07, 0.04, 0.96))
	# Base rich forest-olive terrain disc
	draw_circle(center, radius, Color(0.24, 0.32, 0.16, 1.0))
	# Inner sunlit meadow clearing
	draw_circle(center, radius * 0.72, Color(0.41, 0.49, 0.25, 1.0))

	if _match != null and _match.grid != null:
		var map_w := float(_match.grid.width) * NavGrid.CELL_SIZE_M
		var map_h := float(_match.grid.height) * NavGrid.CELL_SIZE_M

		# Draw slight radial forest canopy texture clipped inside disc
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		for _i in range(44):
			var ang := rng.randf() * TAU
			var dist := rng.randf_range(radius * 0.52, radius * 0.90)
			var tp := center + Vector2(cos(ang), sin(ang)) * dist
			draw_circle(tp, rng.randf_range(5.0, 9.5), Color(0.17, 0.25, 0.11, 0.72))

		# Western coastal sea tint (strictly non-self-intersecting)
		var coast_left := PackedVector2Array()
		var coast_right := PackedVector2Array()
		var coast_wx := WorldMacroAdapter.SEA_WEST_EDGE_M + 8.0
		var coast_cx := center.x + ((coast_wx / map_w) * 2.0 - 1.0) * radius
		for i in range(25):
			var t := float(i) / 24.0
			var y := lerpf(center.y - radius + 2.0, center.y + radius - 2.0, t)
			var dy := y - center.y
			var max_dx := sqrt(maxf(0.0, radius * radius - dy * dy))
			var x_left := center.x - max_dx
			var x_right := minf(coast_cx, center.x + max_dx)
			if x_right > x_left + 1.0:
				coast_left.append(Vector2(x_left, y))
				coast_right.append(Vector2(x_right, y))
		if coast_left.size() >= 2:
			var coast_pts := PackedVector2Array()
			for pt in coast_left:
				coast_pts.append(pt)
			for i in range(coast_right.size() - 1, -1, -1):
				coast_pts.append(coast_right[i])
			draw_colored_polygon(coast_pts, Color(0.14, 0.34, 0.50, 0.95))

		# Actual winding valley river clipped cleanly to circle
		var half_rw := ((WorldMacroAdapter.RIVER_HALF_WIDTH_M + 1.0) / map_w) * 2.0 * radius
		var river_pts := PackedVector2Array()
		var steps := 32
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var wz := t * map_h
			var rx := center.x + ((WorldMacroAdapter.river_center_x(wz) / map_w) * 2.0 - 1.0) * radius
			var y := lerpf(center.y - radius + 2.0, center.y + radius - 2.0, t)
			var dy := y - center.y
			var max_dx := sqrt(maxf(0.0, radius * radius - dy * dy))
			river_pts.append(Vector2(clampf(rx - half_rw, center.x - max_dx, center.x + max_dx), y))
		for i in range(steps, -1, -1):
			var t := float(i) / float(steps)
			var wz := t * map_h
			var rx := center.x + ((WorldMacroAdapter.river_center_x(wz) / map_w) * 2.0 - 1.0) * radius
			var y := lerpf(center.y - radius + 2.0, center.y + radius - 2.0, t)
			var dy := y - center.y
			var max_dx := sqrt(maxf(0.0, radius * radius - dy * dy))
			river_pts.append(Vector2(clampf(rx + half_rw, center.x - max_dx, center.x + max_dx), y))
		draw_colored_polygon(river_pts, Color(0.24, 0.50, 0.62, 1.0))

		# Two sandy ford crossings following the actual winding river X
		for fkey in ["ford_north", "ford_south"]:
			if _match.map_data.has(fkey):
				var fc: Vector2i = _match.map_data[fkey]
				var fw := _match.grid.cell_to_world(fc)
				var fp := _map_to_circle(fw.x, fw.z, map_w, map_h, center, radius)
				draw_rect(Rect2(fp - Vector2(half_rw + 2.5, 4.0), Vector2((half_rw + 2.5) * 2.0, 8.0)), Color(0.78, 0.68, 0.44, 1.0))

		# Permitted entities only (fog-filtered via VisionSystem)
		var perm := _match.vision.get_permitted_view(1, _match.state.entities, _match.state.tick)
		for blip in perm["minimap_blips"]:
			var cell: Vector2i = blip["cell"]
			var bp := _map_to_circle(float(cell.x) * NavGrid.CELL_SIZE_M, float(cell.y) * NavGrid.CELL_SIZE_M, map_w, map_h, center, radius)
			if bp.distance_to(center) > radius - 4.0:
				continue
			var oid := int(blip["owner_id"])
			var col := Color(0.27, 0.56, 0.94) if oid == 1 else Color(0.86, 0.29, 0.22)
			if bool(blip.get("stale", false)):
				col.a = 0.55
			var eid := int(blip.get("entity_id", -1))
			var rec: Dictionary = _match.state.entities.get(eid, {})
			if rec.get("def_id") == &"hall":
				draw_rect(Rect2(bp - Vector2(4.5, 4.5), Vector2(9, 9)), col)
				draw_rect(Rect2(bp - Vector2(4.5, 4.5), Vector2(9, 9)), Color(0.95, 0.90, 0.72), false, 1.0)
			else:
				draw_circle(bp, 2.8, col)

		# Camera viewport indicator box
		if _cam_rig != null:
			var cp := _map_to_circle(_cam_rig.global_position.x, _cam_rig.global_position.z, map_w, map_h, center, radius)
			var box_sz := Vector2(26.0, 20.0)
			draw_rect(Rect2(cp - box_sz * 0.5, box_sz), Color(0.96, 0.93, 0.84, 0.92), false, 1.5)

	# Double ornate antique gold rim
	draw_arc(center, radius, 0.0, TAU, 96, Color(0.82, 0.68, 0.36, 1.0), 2.8, true)
	draw_arc(center, radius + 3.2, 0.0, TAU, 96, Color(0.46, 0.36, 0.18, 0.95), 1.4, true)
