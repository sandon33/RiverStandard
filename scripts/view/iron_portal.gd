extends Node3D

# A freestanding mine head with a dark iron seam, timber shoring and a short tramway.
# All dimensions are in metres. The entrance faces local +Z.
func _ready() -> void:
	var oak := _surface("744128")
	var tie := _surface("45291e")
	var iron := _surface("495060")
	iron.metallic = 0.55
	var rust := _surface("9a5133")
	var dark := _surface("161520")
	var stone := _surface("55535a")
	var slate := _surface("373744")
	var lamp := _surface("f7bb50")
	lamp.emission_enabled = true
	lamp.emission = Color("ffb039")
	for i in 11:
		var angle := (float(i)/10.0)*PI
		var x := cos(angle)*2.1
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radial_segments = 7
		mesh.rings = 4
		rock.mesh = mesh
		rock.position = Vector3(x,0.6,-1.5*sin(angle)+0.3)
		rock.scale = Vector3(2.6,2.6+sin(angle)*3.0+0.44*cos(i*5.0),2.9)
		rock.rotation = Vector3(0.12*i,angle,0.28*cos(i*4.0))
		rock.material_override = stone if i%2 else slate
		add_child(rock)
	_box(Vector3(0,1.25,1.06),Vector3(2.45,2.6,0.32),dark)
	for side in [-1,1]:
		_box(Vector3(side*1.24,1.31,1.39),Vector3(.32,2.94,.38),oak)
		for y in [.32,2.38]:
			_box(Vector3(side*1.24,y,1.39),Vector3(.36,.17,.42),iron)
		_box(Vector3(side*.89,2.26,1.46),Vector3(.22,1.18,.22),tie).rotation.z = side*.76
		_box(Vector3(side*1.7,.88,1.78),Vector3(.48,1.92,.42),rust).rotation.z = -side*.32
		_box(Vector3(side*.47,.30,2.52),Vector3(.09,.1,2.8),iron)
		_box(Vector3(side*1.25,1.95,1.66),Vector3(.18,.28,.16),lamp)
	_box(Vector3(0,2.81,1.44),Vector3(3.56,.38,.52),oak)
	for i in 6:
		_box(Vector3(0,.12,1.41+.46*i),Vector3(1.35,.29,.2),tie)
	for i in 5:
		_box(Vector3(-2.34+.24*i,.22,2.1),Vector3(.21,.45,.32),iron).rotation.z = i*.6


func _surface(hex: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(hex)
	material.roughness = .84
	return material


func _box(pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	add_child(instance)
	return instance
