class_name CameraRig
extends Node3D

## Angled RTS camera with terrain-relative height from 14 to 124 metres.

const MIN_HEIGHT_M: float = 14.0
const MAX_HEIGHT_M: float = 124.0
const DEFAULT_HEIGHT_M: float = 44.0
const PAN_SPEED_MPS: float = 34.0
const ZOOM_STEP_M: float = 4.0
const ROTATE_SPEED_RAD: float = 1.6
const PITCH_DEG: float = -36.0

var height_m: float = DEFAULT_HEIGHT_M
var yaw_rad: float = 0.0
@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	_apply_transform()


func pan(local_dir_xz: Vector2, delta_s: float) -> void:
	if local_dir_xz.length_squared() <= 0.0:
		return
	var d := local_dir_xz.normalized()
	var forward := Vector3(-sin(yaw_rad), 0.0, -cos(yaw_rad))
	var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var scale := clampf(height_m / DEFAULT_HEIGHT_M, 0.7, 1.8)
	global_position += (right * d.x + forward * d.y) * PAN_SPEED_MPS * scale * delta_s
	global_position.x = clampf(global_position.x, -12.0, WorldMacroAdapter.PLAYABLE_SIZE_M + 12.0)
	global_position.z = clampf(global_position.z, -12.0, WorldMacroAdapter.PLAYABLE_SIZE_M + 12.0)
	global_position.y = maxf(0.0,WorldMacroAdapter.get_terrain_height(global_position.x,global_position.z))


func zoom(steps: float) -> void:
	height_m = clampf(height_m - steps * ZOOM_STEP_M, MIN_HEIGHT_M, MAX_HEIGHT_M)
	_apply_transform()


func rotate_yaw(dir: float, delta_s: float) -> void:
	yaw_rad += dir * ROTATE_SPEED_RAD * delta_s
	_apply_transform()


func focus_point(world_pos: Vector3) -> void:
	global_position = Vector3(world_pos.x, 0.0, world_pos.z)


func _apply_transform() -> void:
	rotation = Vector3(0.0, yaw_rad, 0.0)
	if camera == null:
		camera = get_node_or_null("Camera3D") as Camera3D
	if camera != null:
		var back_dist := height_m * 1.25
		camera.position = Vector3(0.0, height_m, back_dist)
		camera.rotation_degrees = Vector3(PITCH_DEG, 0.0, 0.0)
