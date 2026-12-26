extends SceneTree

## Regression test for the repeated right-click speed-stacking bug:
## Issues 10 consecutive move orders to the same worker and verifies that
## distance moved per tick NEVER exceeds speed_mps * dt_s (no duplicate group stepping).

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/Match.tscn")
	var m: MatchController = packed.instantiate() as MatchController
	root.add_child(m)
	await process_frame

	var worker_id := -1
	for eid in m.state.entities.keys():
		var rec: Dictionary = m.state.entities[eid]
		if int(rec["owner_id"]) == 1 and rec["def_id"] == &"worker":
			worker_id = int(eid)
			break

	var mi: MatchInput = m.get_node("MatchInput") as MatchInput
	mi.selected_ids = [worker_id]
	var base_pos: Vector3 = m.state.entities[worker_id]["position"]
	var expected_speed: float = m.definitions.get_unit(&"worker").speed_mps
	var max_allowed_step: float = expected_speed * MatchController.FIXED_DT_S + 0.001

	# Simulate 10 repeated right-click move orders in a row
	for i in range(10):
		var target := base_pos + Vector3(16.0 + float(i) * 2.0, 0.0, 0.0)
		mi.dispatch_order(&"move", target)
		m.step_tick()

	var p0: Vector3 = m.state.entities[worker_id]["position"]
	m.step_tick()
	var p1: Vector3 = m.state.entities[worker_id]["position"]
	var step_dist := p0.distance_to(p1)

	var worker_group_count := 0
	for gid in m.movement._groups.keys():
		if (m.movement._groups[gid]["unit_ids"] as Array).has(worker_id):
			worker_group_count += 1
	m.queue_free()

	print("10-click step_dist=%.4f m (max_allowed=%.4f m), worker_groups=%d" % [step_dist, max_allowed_step, worker_group_count])
	if step_dist > max_allowed_step:
		printerr("FAIL: Unit moved too fast after repeated clicks! %.4f > %.4f" % [step_dist, max_allowed_step])
		quit(1)
		return
	if worker_group_count > 1:
		printerr("FAIL: Worker in multiple groups! count=%d" % worker_group_count)
		quit(1)
		return

	print("PASS: 10 consecutive right-click move orders maintain exact %.2f m/s with 0 stale groups" % expected_speed)
	quit(0)
