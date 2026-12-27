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
		var map_w := float(_match.grid.width) * _match.grid.cell_size_m
		var map_h := float(_match.grid.height) * _match.grid.cell_size_m

		for ridge: Vector4 in WorldMacroAdapter.PEAKS:
			var peak := _map_to_circle(ridge.x,ridge.y,map_w,map_h,center,radius)
			var extent := minf(radius-peak.distance_to(center),ridge.z*radius*2/map_w)
			if extent > 0:
				draw_circle(peak,extent,Color("#74654c"))
				draw_circle(peak,extent*.57,Color("#a99b81"))
		for source in _match.map_data.get("resources",[]):
			if source.kind != &"wood": continue
			var p := _match.grid.cell_to_world(source.cell)
			var tree := _map_to_circle(p.x,p.z,map_w,map_h,center,radius)
			if tree.distance_to(center) < radius-3:
				draw_circle(tree,2.6,Color("#32451e"))

		# Western coastal sea tint (strictly non-self-intersecting)
		var coast_left := PackedVector2Array()
		var coast_right := PackedVector2Array()

		for i in range(25):
			var t := float(i) / 24.0
			var coast_cx := center.x + (WorldMacroAdapter.coast_x(t*map_h)/map_w*2.0-1.0)*radius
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
		var steps := 120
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

		# Match source IDs to the live economy so depleted mines disappear.
		var ore_colors := {&"gold": Color("#ffd665"), &"iron": Color("#b4baca"), &"stone": Color("#ede3cc")}
		for source in _match.economy.sources.values():
			if not ore_colors.has(source.kind) or source.amount <= 0:
				continue
			var pos: Vector3 = source.position
			if not _match.vision.is_cell_explored(1, _match.grid.world_to_cell(pos)):
				continue
			var marker := _map_to_circle(pos.x, pos.z, map_w, map_h, center, radius)
			if marker.distance_to(center) < radius - 3:
				draw_circle(marker, 3.0, Color("#30291e"))
				draw_circle(marker, 2.0, ore_colors[source.kind])

		# Permitted entities only (fog-filtered via VisionSystem)
		var perm := _match.vision.get_permitted_view(1, _match.state.entities, _match.state.tick)
		for blip in perm["minimap_blips"]:
			var cell: Vector2i = blip["cell"]
			var bp := _map_to_circle(float(cell.x) * _match.grid.cell_size_m, float(cell.y) * _match.grid.cell_size_m, map_w, map_h, center, radius)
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
			var box_sz := Vector2(2.4, 1.8) * radius * _cam_rig.height_m / map_w
			draw_rect(Rect2(cp - box_sz * 0.5, box_sz), Color(0.96, 0.93, 0.84, 0.92), false, 1.5)

	# Double ornate antique gold rim
	draw_arc(center, radius, 0.0, TAU, 96, Color(0.82, 0.68, 0.36, 1.0), 2.8, true)
	draw_arc(center, radius + 3.2, 0.0, TAU, 96, Color(0.46, 0.36, 0.18, 0.95), 1.4, true)
