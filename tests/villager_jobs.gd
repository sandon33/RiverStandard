extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var m := preload("res://scenes/Match.tscn").instantiate() as MatchController
	root.add_child(m)
	m.set_physics_process(false)
	var views := m.get_node("Entities") as EntityViewManager
	var ids := []
	for id in m.economy.workers:
		if m.economy.workers[id].owner_id == 1: ids.append(id)
	for t in 120: m.step_tick()
	var center: Vector2i = m.state.entities[m.hall_ids[1]].cell
	var site := GovernorAI._find_build_site(m.grid,center+Vector2i(15,12),m.definitions.get_building(&"plot").footprint)
	var result := m.issue_build(1,&"plot",site)
	assert(result.placed)
	var seen := {}
	for t in 440:
		m.step_tick()
		if t%20==0:
			views._process(.3)
			for id in ids: seen[views._anims[id].current_animation]=true
	assert(m.economy.sources.has(result.building_id))
	var targets := [result.building_id]
	for kind in [&"wood",&"stone",&"fish"]:
		var nearest := INF
		var sid := -1
		for key in m.economy.sources:
			var src: Dictionary = m.economy.sources[key]
			if src.kind != kind and not (kind==&"fish" and src.get("activity","")=="Fishing"): continue
			var d: float = src.position.distance_to(m.grid.cell_to_world(center))
			if d < nearest:
				nearest = d
				sid = key
		targets.append(sid)
	for i in targets.size():
		assert(m.find_source_near(m.economy.sources[targets[i]].position) == targets[i])
		assert(m.economy.assign_gather(ids[i],targets[i]))
	for t in 1000:
		m.step_tick()
		if t%10==0:
			views._process(.3)
			for id in ids: seen[views._anims[id].current_animation]=true
	print("Work clips ",seen)
	var dying: AnimationPlayer = views._anims[ids[8]]
	m._remove_entity(ids[8])
	assert(dying.current_animation=="Death")
	dying.advance(2.0)
	await process_frame
	await process_frame
	assert(not is_instance_valid(dying))
	for clip in ["Build","Farm","Fishing","Chop","Mine","CarryWood","CarryStone"]:
		assert(seen.has(clip),clip)
	print("PASS live work and death cleanup")
	quit()
