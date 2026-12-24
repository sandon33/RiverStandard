extends Control

## Live Twin Fords minimap: draws land, river, both fords, player entities,
## permitted visible enemies, and camera position marker.

var _match: MatchController
var _cam_rig: CameraRig


func _ready() -> void:
	_match = get_node_or_null("../../../..") as MatchController
	_cam_rig = get_node_or_null("../../../../CameraRig") as CameraRig


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var s := size
	# Base grass background
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.42, 0.49, 0.32, 1.0))

	if _match == null or _match.grid == null:
		return
	var map_w := float(_match.grid.width) * NavGrid.CELL_SIZE_M
	var map_h := float(_match.grid.height) * NavGrid.CELL_SIZE_M

	# River strip (cols 45..50 -> X 90..102 m)
	var rx0 := (90.0 / map_w) * s.x
	var rw := (12.0 / map_w) * s.x
	draw_rect(Rect2(Vector2(rx0, 0), Vector2(rw, s.y)), Color(0.27, 0.43, 0.45, 1.0))

	# Ford crossings
	var fy_n0 := (48.0 / map_h) * s.y
	var fh := (12.0 / map_h) * s.y
	var fy_s0 := (132.0 / map_h) * s.y
	draw_rect(Rect2(Vector2(rx0 - 1, fy_n0), Vector2(rw + 2, fh)), Color(0.76, 0.66, 0.46, 1.0))
	draw_rect(Rect2(Vector2(rx0 - 1, fy_s0), Vector2(rw + 2, fh)), Color(0.76, 0.66, 0.46, 1.0))

	# Permitted entities only (fog-filtered via VisionSystem)
	var perm := _match.vision.get_permitted_view(1, _match.state.entities, _match.state.tick)
	for blip in perm["minimap_blips"]:
		var cell: Vector2i = blip["cell"]
		var px := (float(cell.x) / float(_match.grid.width)) * s.x
		var py := (float(cell.y) / float(_match.grid.height)) * s.y
		var oid := int(blip["owner_id"])
		var col := Color(0.32, 0.56, 0.90) if oid == 1 else Color(0.82, 0.32, 0.25)
		if bool(blip.get("stale", false)):
			col.a = 0.55
		draw_circle(Vector2(px, py), 3.0, col)

	# Camera focus indicator
	if _cam_rig != null:
		var cx := clampf(_cam_rig.global_position.x / map_w, 0.0, 1.0) * s.x
		var cy := clampf(_cam_rig.global_position.z / map_h, 0.0, 1.0) * s.y
		draw_rect(Rect2(Vector2(cx - 10, cy - 8), Vector2(20, 16)), Color(0.95, 0.91, 0.82, 0.9), false, 1.5)
