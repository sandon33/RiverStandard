class_name FogOverlay
extends MeshInstance3D

## World-space fog-of-war overlay driven by VisionSystem and shaders/fog.gdshader.
## Updates a grid-sized R8 ImageTexture every 4 ticks (0 = unknown, 128 = explored, 255 = visible).

const UPDATE_EVERY_TICKS: int = 4

var _match: MatchController
var _image: Image
var _texture: ImageTexture
var _shader_mat: ShaderMaterial
var _last_updated_tick: int = -999


func _ready() -> void:
	_match = get_node_or_null("..") as MatchController
	var sh := load("res://shaders/fog.gdshader") as Shader
	if sh == null:
		return

	if _match == null:
		return
	var w := _match.vision.width
	var h := _match.vision.height
	var map_w := float(w) * _match.vision.cell_size_m
	var map_h := float(h) * _match.vision.cell_size_m

	var pm := PlaneMesh.new()
	pm.size = Vector2(map_w, map_h)
	mesh = pm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 900.0
	position = Vector3(map_w * 0.5, 6.2, map_h * 0.5) # hovers cleanly above undulating terrain & low units

	_image = Image.create(w, h, false, Image.FORMAT_R8)
	_image.fill(Color(0.0, 0.0, 0.0, 1.0))
	_texture = ImageTexture.create_from_image(_image)

	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = sh
	_shader_mat.render_priority = 50
	_shader_mat.set_shader_parameter("world_size", Vector2(map_w,map_h))
	_shader_mat.set_shader_parameter("fog_mask", _texture)
	_shader_mat.set_shader_parameter("unknown_color", Color(0.08, 0.09, 0.10, 0.24))
	_shader_mat.set_shader_parameter("explored_color", Color(0.10, 0.11, 0.12, 0.16))
	material_override = _shader_mat

	if _match != null:
		_match.match_initialized.connect(func(_d): _refresh_now())
		_match.entity_spawned.connect(func(_id): _refresh_now())
		_match.entity_removed.connect(func(_id): _refresh_now())
		_refresh_now()


func _process(_delta: float) -> void:
	if _match == null or _image == null:
		return
	if abs(_match.state.tick - _last_updated_tick) >= UPDATE_EVERY_TICKS:
		_refresh_now()


func _refresh_now() -> void:
	if _match == null or _match.vision == null or _image == null:
		return
	_last_updated_tick = _match.state.tick
	var vis := _match.vision
	var w := vis.width
	var h := vis.height
	_image.set_data(w, h, false, Image.FORMAT_R8, vis.fog_bytes(1))
	_texture.update(_image)
