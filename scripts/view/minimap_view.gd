extends Control

const N := 144
var chart := Image.create(N,N,false,Image.FORMAT_RGB8)
var surface := ImageTexture.create_from_image(chart)
var elapsed := 1.0
@onready var game := get_node("../../../..") as MatchController
@onready var rig := game.get_node("CameraRig") as CameraRig

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	tooltip_text = "Click to move the camera"
	mouse_default_cursor_shape = CURSOR_POINTING_HAND

func _has_point(p: Vector2) -> bool:
	return (p-size*.5).abs().dot(Vector2.ONE) <= size.x*.5

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var uv: Vector2 = (event.position-size*.5).rotated(-PI*.25)/_side()+Vector2.ONE*.5
		var extent := game.grid.width*game.grid.cell_size_m
		rig.focus_point(Vector3(clampf(uv.x,0,1)*extent,0,clampf(uv.y,0,1)*extent))
		accept_event()

func _side() -> float:
	return (size.x-12)*.70710678

func _process(delta: float) -> void:
	if game.grid == null: return
	elapsed += delta
	if elapsed >= .45:
		elapsed = 0
		var colors := [Color("#59603b"),Color("#426676"),Color("#769693"),Color("#88806c")]
		for y in N:
			for x in N:
				var c := Vector2i((x+.5)*game.grid.width/N,(y+.5)*game.grid.height/N)
				var sight := game.vision.get_cell_state(1,c)
				var col := Color("#060a0b")
				if sight:
					col = colors[game.grid.get_cell_type(c)]
					if sight == 1: col = col.darkened(.4)
				chart.set_pixel(x,y,col)
		surface.update(chart)
	queue_redraw()

func _draw() -> void:
	if game.grid == null: return
	var side := _side()
	var origin := Vector2.ONE*(-side*.5)
	draw_set_transform(size*.5,PI*.25)
	var area := Rect2(origin,Vector2.ONE*side)
	draw_rect(area.grow(5),Color("#151c1c"))
	draw_rect(area.grow(1),Color("#938c70"),false,1.5,true)
	draw_texture_rect(surface,area,false)
	var ratio := side/game.grid.width
	for src in game.map_data.resources:
		if src.kind in [&"wood",&"food"] or not game.vision.is_cell_explored(1,src.cell): continue
		draw_circle(origin+Vector2(src.cell)*ratio,2,Color("#edcb7d"))
	for b in game.vision.get_permitted_view(1,game.state.entities,game.state.tick).minimap_blips:
		var col := Color("#89d7ff") if b.owner_id == 1 else Color("#ff805d")
		if b.get("stale",false): col.a = .45
		draw_circle(origin+Vector2(b.cell)*ratio,2.2,col)
	var corners := PackedVector2Array()
	var bounds := get_viewport_rect().size
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
		var dir := rig.camera.project_ray_normal(uv*bounds)
		var p := rig.camera.global_position
		p += dir*((rig.global_position.y-p.y)/minf(-.01,dir.y))
		corners.append((origin+Vector2(p.x,p.z)*ratio/game.grid.cell_size_m).clamp(origin,-origin))
	draw_polyline(corners,Color.WHITE,1.5,true)
