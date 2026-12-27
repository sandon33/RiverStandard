extends Node

const OUT := "res://docs/evidence/oyster_reach/"

func _ready() -> void:
	var m := preload("res://scenes/Match.tscn").instantiate() as MatchController
	add_child(m)
	m.set_physics_process(false)
	var rig := m.get_node("CameraRig") as CameraRig
	var controls := m.get_node("MatchInput") as MatchInput
	var miners: Array[int] = []
	for id in m.economy.workers:
		if m.economy.workers[id].owner_id == 1:
			miners.append(id)
	var kinds := [&"iron",&"gold",&"stone"]
	var initial := {}
	var iron_pos := Vector3.ZERO
	for i in kinds.size():
		var kind: StringName = kinds[i]
		var target := -1
		var distance := INF
		for sid in m.economy.sources:
			var source: Dictionary = m.economy.sources[sid]
			var d := rig.position.distance_to(source.position)
			if source.kind == kind and d < distance:
				distance = d
				target = sid
		if target < 0:
			push_error("Missing ore site")
			get_tree().quit(1)
			return
		var pos: Vector3 = m.economy.sources[target].position
		if kind == &"iron":
			iron_pos = pos
		initial[kind] = m.economy.get_stock(1,kind)
		controls.selected_ids.assign([miners[i]])
		var order := controls.dispatch_order(&"gather",pos,target)
		if not order.accepted:
			push_error("Rejected gather")
			get_tree().quit(1)
			return
	rig.focus_point(iron_pos)
	rig.zoom(5)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var captured := false
	for tick in 2400:
		m.step_tick()
		if not captured and m.economy.workers[miners[0]].state == EconomySystem.WorkerState.GATHERING:
			for i in 14:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			captured = get_viewport().get_texture().get_image().save_png(OUT+"iron.png") == OK
		if tick % 100 == 0:
			await get_tree().process_frame
		if kinds.all(func(k): return m.economy.get_stock(1,k) >= initial[k]+10):
			break
	var snap := SnapshotStore.capture_snapshot(m.state,m.economy,m.production,m.research)
	var restored := EconomySystem.new()
	var success := SnapshotStore.apply_snapshot(JSON.parse_string(JSON.stringify(snap)),MatchState.new(),restored,ProductionSystem.new(),null,CombatSystem.new())
	for kind in kinds:
		var delta := m.economy.get_stock(1,kind) - int(initial[kind])
		print(kind," delivered ",delta)
		success = success and delta >= 10 and restored.get_stock(1,kind) == m.economy.get_stock(1,kind)
	print("Expansion mine deliveries and stock round trip: ",success and captured)
	get_tree().quit(0 if success and captured else 1)
