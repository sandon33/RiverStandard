class_name FogOverlay
extends MeshInstance3D

## World-space fog-of-war overlay driven by VisionSystem and shaders/fog.gdshader.
## Updates a 96x96 L8 ImageTexture every 4 ticks (0 = unknown, 128 = explored, 255 = visible).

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

	var w := 192
	var h := 192
	if _match != null and _match.vision != null:
		w = _match.vision.width
		h = _match.vision.height
	var map_w := float(w) * NavGrid.CELL_SIZE_M
	var map_h := float(h) * NavGrid.CELL_SIZE_M

	var pm := PlaneMesh.new()
	pm.size = Vector2(map_w, map_h)
	mesh = pm
	position = Vector3(map_w * 0.5, 6.2, map_h * 0.5) # hovers cleanly above undulating terrain & low units

	_image = Image.create(w, h, false, Image.FORMAT_R8)
	_image.fill(Color(0.0, 0.0, 0.0, 1.0))
	_texture = ImageTexture.create_from_image(_image)

	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = sh
	_shader_mat.set_shader_parameter("fog_mask", _texture)
	_shader_mat.set_shader_parameter("unknown_color", Color(0.08, 0.09, 0.10, 0.86))
	_shader_mat.set_shader_parameter("explored_color", Color(0.10, 0.11, 0.12, 0.42))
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
	for y in range(h):
		for x in range(w):
			var st := vis.get_cell_state(1, Vector2i(x, y))
			var v := 0.0
			if st == VisionSystem.VisibilityState.VISIBLE:
				v = 1.0
			elif st == VisionSystem.VisibilityState.EXPLORED:
				v = 0.5
			_image.set_pixel(x, y, Color(v, 0.0, 0.0, 1.0))
	_texture.update(_image)
