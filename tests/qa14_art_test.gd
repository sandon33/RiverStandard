extends SceneTree

## QA-14: Art & rigged worker animation verification (P14-T001 & P14-T002)
## Pass condition: One contact event per loop over 30 loops and no floating feet.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	# 1. Verify exactly 1 contact event per loop over 30 loops (30.0 s at 30 fps)
	var ev := WorkerAnimEvents.new()
	var total_events := 0
	var dt := 0.05
	for _tick in range(600): # 30.0 s = 30 loops
		total_events += ev.step(dt)
	_assert_true(ev.loop_index == 30, "Expected 30 completed loops, got %d" % ev.loop_index)
	_assert_true(total_events == 30 and ev.contact_count == 30, "Expected exactly 30 contact events over 30 loops, got %d" % total_events)

	# 2. Verify all exported Blender GLBs load, sit grounded at Y=0 (no floating feet), and match target heights
	var checks := [
		{"path": "res://assets/models/units/U01.glb", "min_h": 1.65, "max_h": 1.85, "expect_anim": true},
		{"path": "res://assets/models/units/U02_guard.glb", "min_h": 1.75, "max_h": 1.95, "expect_anim": false},
		{"path": "res://assets/models/buildings/B01_hall.glb", "min_h": 5.0, "max_h": 9.0, "expect_anim": false},
		{"path": "res://assets/models/buildings/B04_yard.glb", "min_h": 2.4, "max_h": 3.5, "expect_anim": false},
	]
	for ch in checks:
		var path: String = ch["path"]
		var packed: PackedScene = load(path)
		_assert_true(packed != null, "Asset must load: %s" % path)
		if packed == null:
			continue
		var inst := packed.instantiate()
		var meshes: Array[MeshInstance3D] = []
		var anim_players: Array[AnimationPlayer] = []
		_collect(inst, meshes, anim_players)
		_assert_true(not meshes.is_empty(), "Asset must have mesh: %s" % path)
		if not meshes.is_empty():
			var aabb := meshes[0].get_aabb()
			var min_y := aabb.position.y + meshes[0].transform.origin.y
			var h := aabb.size.y
			_assert_true(abs(min_y) < 0.03, "%s must not float (min_y=%f)" % [path, min_y])
			_assert_true(h >= float(ch["min_h"]) and h <= float(ch["max_h"]), "%s height out of range: %f" % [path, h])
		if bool(ch["expect_anim"]):
			_assert_true(not anim_players.is_empty(), "%s must contain AnimationPlayer with Chop clip" % path)
			if not anim_players.is_empty():
				var list := anim_players[0].get_animation_list()
				_assert_true(list.has("Chop"), "%s must have 'Chop' clip, got %s" % [path, str(list)])
		inst.free()

	if _failed:
		printerr("QA-14 FAILED")
		quit(1)
		return

	print("PASS: QA-14 art (30 contact events over 30 loops, U01 rigged with Chop clip, B01/B04/U02 grounded with zero floating feet)")
	quit(0)


func _collect(node: Node, meshes: Array[MeshInstance3D], anims: Array[AnimationPlayer]) -> void:
	if node is MeshInstance3D:
		meshes.append(node)
	elif node is AnimationPlayer:
		anims.append(node)
	for c in node.get_children():
		_collect(c, meshes, anims)
