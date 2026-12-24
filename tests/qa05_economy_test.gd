extends SceneTree

## QA-05: Gathering & U01 worker verification (P05-T001 & P05-T002)
## Pass condition: Two workers deliver 160 wood in controlled 120 s fixture,
## redirect cleanly after depot removal with cargo intact, and U01.glb imports upright (~1.75 m).

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	# 1. Verify controlled 120 s wood gathering fixture (docs/balancing.md)
	var eco := EconomySystem.new()
	eco.init_player_stock(1, 0, 0, 0, 0)
	eco.register_depot(1, 1, Vector3(0.0, 0.0, 0.0))
	eco.register_source(10, &"wood", 500, Vector3(6.0, 0.0, 0.0), 2) # 6 m each way, 2 free slots

	eco.register_worker(1, 1, Vector3(0.0, 0.0, 0.0), 3.0)
	eco.register_worker(2, 1, Vector3(0.0, 0.0, 0.0), 3.0)
	eco.register_worker(3, 1, Vector3(0.0, 0.0, 0.0), 3.0)

	_assert_true(eco.assign_gather(1, 10), "Worker 1 must reserve slot 1")
	_assert_true(eco.assign_gather(2, 10), "Worker 2 must reserve slot 2")
	_assert_true(not eco.assign_gather(3, 10), "Worker 3 must be rejected when 2 slots full")

	var dt := 0.05
	for _tick in range(2400): # 120.0 simulated seconds
		eco.step(dt)

	var wood_deposited := eco.get_stock(1, &"wood")
	_assert_true(wood_deposited == 160, "Expected 160 wood deposited in 120 s, got %d" % wood_deposited)
	_assert_true(eco.deposited_events == 16, "Expected 16 deposit events (8 per worker), got %d" % eco.deposited_events)

	# 2. Verify duplicate deposit receipt protection
	eco.workers[1]["cargo"] = 10.0
	eco.workers[1]["cargo_kind"] = &"wood"
	_assert_true(not eco.deposit_once(1, 1), "Duplicate deposit receipt must be ignored")
	_assert_true(eco.get_stock(1, &"wood") == 160, "Duplicate receipt must not double-credit stock")

	# 3. Verify depot removal redirects returning worker with cargo intact
	var eco2 := EconomySystem.new()
	eco2.init_player_stock(1, 0, 0, 0, 0)
	eco2.register_depot(1, 1, Vector3(0.0, 0.0, 0.0))
	eco2.register_depot(2, 1, Vector3(12.0, 0.0, 0.0))
	eco2.register_source(10, &"wood", 100, Vector3(6.0, 0.0, 0.0), 2)
	eco2.register_worker(1, 1, Vector3(6.0, 0.0, 0.0), 3.0)
	eco2.workers[1]["source_id"] = 10
	eco2.workers[1]["depot_id"] = 1
	eco2.workers[1]["cargo_kind"] = &"wood"
	eco2.workers[1]["cargo"] = 10.0
	eco2.workers[1]["state"] = EconomySystem.WorkerState.TO_DEPOT

	var redirected := eco2.remove_depot(1)
	_assert_true(redirected == 1, "Expected 1 worker redirected after depot removal, got %d" % redirected)
	_assert_true(int(eco2.workers[1]["depot_id"]) == 2, "Worker must redirect to depot 2")
	_assert_true(abs(float(eco2.workers[1]["cargo"]) - 10.0) < 0.001, "Cargo must remain intact during redirect")

	for _tick in range(60): # 3.0 s to walk 6 m to depot 2
		eco2.step(dt)
	_assert_true(eco2.get_stock(1, &"wood") == 10, "Redirected worker must deposit 10 wood at depot 2, got %d" % eco2.get_stock(1, &"wood"))

	# 4. Verify imported Blender U01 worker GLB (~1.75 m tall, grounded at Y=0)
	var packed: PackedScene = load("res://assets/models/units/U01.glb")
	_assert_true(packed != null, "res://assets/models/units/U01.glb must load")
	if packed != null:
		var inst := packed.instantiate()
		var meshes: Array[MeshInstance3D] = []
		_collect_meshes(inst, meshes)
		_assert_true(not meshes.is_empty(), "U01.glb must contain a mesh")
		if not meshes.is_empty():
			var aabb := meshes[0].get_aabb()
			var min_y := aabb.position.y + meshes[0].transform.origin.y
			var height := aabb.size.y
			_assert_true(abs(min_y - 0.0) < 0.02, "U01 worker feet must rest on Y=0, got min_y=%f" % min_y)
			_assert_true(abs(height - 1.75) < 0.05, "U01 worker height must be ~1.75 m, got %f" % height)
		inst.free()

	if _failed:
		printerr("QA-05 FAILED")
		quit(1)
		return

	print("PASS: QA-05 economy (160 wood in 120s, slot limits, no double-credit, depot-removal redirect, U01.glb verified)")
	quit(0)


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		_collect_meshes(c, out)
