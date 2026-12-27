class_name MatchController
extends Node3D

## Root controller for a single playable match instance.
## Owns MatchState, immutable Definitions, and all connected simulation systems.
## Visual presentation lives cleanly in TerrainRenderer, EntityViewManager, and RuntimeHUD.

signal tick_completed(tick_index: int, sim_time_s: float)
signal match_initialized(map_data: Dictionary)
signal match_restarted(match_seed: int)
signal match_ended(result: StringName)
signal entity_spawned(entity_id: int)
signal entity_removed(entity_id: int)
signal hud_message(text: String)

const FIXED_DT_S: float = 0.05
const FIXED_DT_MS: int = 50
const DEFAULT_SEED: int = 41

var definitions: Definitions = Definitions.new()
var state: MatchState = MatchState.new()
var commands: CommandQueue = CommandQueue.new()
var economy: EconomySystem = EconomySystem.new()
var construction: ConstructionSystem = ConstructionSystem.new()
var production: ProductionSystem = ProductionSystem.new()
var combat: CombatSystem = CombatSystem.new()
var vision: VisionSystem = VisionSystem.new(TwinFordsGenerator.GRID_SIZE, TwinFordsGenerator.GRID_SIZE, TwinFordsGenerator.CELL_M)
var research: ResearchSystem = ResearchSystem.new()
var movement: MovementSystem = MovementSystem.new()
var territory: TerritorySystem = TerritorySystem.new()
var governor: GovernorAI = GovernorAI.new()
var grid: NavGrid = NavGrid.new()
var map_data: Dictionary = {}
var culture: CultureDef
var hall_ids: Dictionary = {}
var campfire_positions: Dictionary = {} # owner_id -> Vector3
var rally_points: Dictionary = {} # owner_id -> Vector3
var tutorial: TutorialTracker = TutorialTracker.new()

var paused: bool = false
var _accumulator_s: float = 0.0
var _initialized: bool = false
var _next_group_id: int = 1
var _next_building_id: int = 9000
var _scout_targets: Array[Vector2i] = []
var _rally_flags: Dictionary = {} # owner_id -> Node3D
var _rally_pennants: Dictionary = {} # owner_id -> Node3D
var _rally_anim_t: float = 0.0
var _settler_migration_active: bool = false
var _settler_migration_timer_s: float = 0.0

const SETTLER_MIGRATION_INTERVAL_S: float = 4.0


func _ready() -> void:
	if not _initialized:
		start_match(DEFAULT_SEED)


func _physics_process(delta: float) -> void:
	if not _initialized or paused or state.phase != MatchState.Phase.ACTIVE:
		return
	advance_time(delta)


func _process(delta: float) -> void:
	if _rally_pennants.is_empty():
		return
	_rally_anim_t += delta
	var sway := sin(_rally_anim_t * 3.8) * 0.16
	for oid in _rally_pennants.keys():
		var pen := _rally_pennants[oid] as Node3D
		if pen != null and is_instance_valid(pen):
			pen.rotation.y = sway


func start_match(match_seed: int = DEFAULT_SEED) -> void:
	definitions.load_defaults(TwinFordsGenerator.CELL_M)
	var errors := definitions.validate()
	assert(errors.is_empty(), "Definitions validation failed: %s" % ", ".join(errors))

	if culture == null:
		culture = load("res://resources/league.tres") as CultureDef
	if culture == null:
		culture = CultureDef.new()

	_accumulator_s = 0.0
	paused = false
	_next_group_id = 1
	_next_building_id = 9000
	_settler_migration_active = false
	_settler_migration_timer_s = 0.0
	commands.clear()
	movement.clear()
	territory.clear()
	tutorial.reset()

	var boot := MatchBootstrap.setup_mirrored_match(
		match_seed, culture, definitions, state, economy, construction,
		production, combat, vision, research, governor
	)
	grid = boot["grid"]
	map_data = boot["map_data"]
	hall_ids = boot["hall_ids"]
	campfire_positions = boot.get("campfire_positions", {})

	# Default gather point on start & restart is the campfire plaza outside each Town Hall
	rally_points.clear()
	for oid in hall_ids.keys():
		var default_rally: Vector3 = campfire_positions.get(oid, state.entities[hall_ids[oid]]["position"] + Vector3(0.0, 0.0, 10.2 if int(oid) == 1 else -10.2))
		rally_points[oid] = default_rally
		production.set_rally_point(int(hall_ids[oid]), grid.world_to_cell(default_rally))

	# Spawn 3D bonfire props + PYROLUX Lite fire VFX near each City Hall
	_spawn_campfires()

	# Spawn AoE-style 3D waving gather-point flag for Player 1
	_spawn_rally_flags()

	# Send Player 1's starting workers from the City Hall gate to gather around the gather point / campfire
	_gather_workers_at_campfire(1)

	# Register the two fixed River Standard crossing sites
	var stds: Array = map_data.get("standards", [])
	for i in range(stds.size()):
		territory.register_site(i + 1, grid.cell_to_world(stds[i]), 0)

	_scout_targets = [map_data["ford_north"], map_data["ford_south"]]

	# Assign initial AI gathering so opponent visibly works right away
	_assign_initial_ai_workers()

	# Center camera on local player's hall + campfire plaza at startup
	var cam_rig := get_node_or_null("CameraRig") as CameraRig
	if cam_rig != null and hall_ids.has(1):
		var hall_pos: Vector3 = state.entities[hall_ids[1]]["position"]
		var focus_pos: Vector3 = hall_pos
		if campfire_positions.has(1):
			focus_pos = hall_pos.lerp(campfire_positions[1], 0.35)
		cam_rig.focus_point(focus_pos)

	_initialized = true
	match_initialized.emit(map_data)


func _spawn_campfires() -> void:
	var fx_root := get_node_or_null("Effects") as Node3D
	if fx_root == null:
		return
	for child in fx_root.get_children():
		if child.name.begins_with("Campfire_"):
			child.queue_free()

	var bonfire_scene := load("res://assets/models/props/quaternius_cc0/bonfire.glb") as PackedScene
	var pyrolux_scene := load("res://addons/pyrolux_fx/presets/3d/fire_campfire.tscn") as PackedScene

	for oid in campfire_positions.keys():
		var fpos: Vector3 = campfire_positions[oid]
		fpos.y = WorldMacroAdapter.get_terrain_height(fpos.x, fpos.z)
		var holder := Node3D.new()
		holder.name = "Campfire_%d" % int(oid)
		holder.position = fpos

		if bonfire_scene != null:
			var logs := bonfire_scene.instantiate() as Node3D
			logs.scale = Vector3(0.62, 0.62, 0.62)
			holder.add_child(logs)

		if pyrolux_scene != null:
			var fire_fx := pyrolux_scene.instantiate() as Node3D
			fire_fx.position = Vector3(0.0, 0.14, 0.0)
			fire_fx.scale = Vector3(0.55, 0.55, 0.55)
			fire_fx.set("smoke", 0)
			fire_fx.set("smoke_opacity", 0.0)
			holder.add_child(fire_fx)

		var light := OmniLight3D.new()
		light.position = Vector3(0.0, 0.85, 0.0)
		light.light_color = Color(1.0, 0.62, 0.24, 1.0)
		light.light_energy = 1.7
		light.omni_range = 7.5
		light.omni_attenuation = 1.5
		holder.add_child(light)

		fx_root.add_child(holder)


func _spawn_rally_flags() -> void:
	var fx_root := get_node_or_null("Effects") as Node3D
	if fx_root == null:
		return
	for child in fx_root.get_children():
		if child.name.begins_with("RallyFlag_"):
			child.queue_free()
	_rally_flags.clear()
	_rally_pennants.clear()

	if not rally_points.has(1):
		return
	var rpos: Vector3 = rally_points[1]
	rpos.y = WorldMacroAdapter.get_terrain_height(rpos.x, rpos.z)
	var holder := Node3D.new()
	holder.name = "RallyFlag_1"
	holder.position = rpos

	# Gold pole
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.055
	pole_mesh.bottom_radius = 0.07
	pole_mesh.height = 2.6
	pole.mesh = pole_mesh
	pole.position = Vector3(0.0, 1.3, 0.0)
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.92, 0.72, 0.24, 1.0)
	gold_mat.metallic = 0.75
	gold_mat.roughness = 0.28
	pole.material_override = gold_mat
	holder.add_child(pole)

	# Gold finial ball
	var finial := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.12
	ball.height = 0.24
	finial.mesh = ball
	finial.position = Vector3(0.0, 2.65, 0.0)
	finial.material_override = gold_mat
	holder.add_child(finial)

	# Blue waving pennant pivoted at the pole edge
	var pivot := Node3D.new()
	pivot.name = "PennantPivot"
	pivot.position = Vector3(0.0, 2.22, 0.0)
	var pen := MeshInstance3D.new()
	var pen_mesh := BoxMesh.new()
	pen_mesh.size = Vector3(1.1, 0.62, 0.06)
	pen.mesh = pen_mesh
	pen.position = Vector3(0.55, 0.0, 0.0)
	var flag_mat := StandardMaterial3D.new()
	flag_mat.albedo_color = Color(0.18, 0.48, 0.94, 1.0)
	flag_mat.emission_enabled = true
	flag_mat.emission = Color(0.12, 0.36, 0.85, 1.0)
	flag_mat.emission_energy_multiplier = 0.45
	pen.material_override = flag_mat
	pivot.add_child(pen)
	holder.add_child(pivot)

	fx_root.add_child(holder)
	_rally_flags[1] = holder
	_rally_pennants[1] = pivot


func set_rally_point(owner_id: int, world_pos: Vector3) -> void:
	var cell := grid.world_to_cell(world_pos)
	cell.x = clampi(cell.x, 1, grid.width - 2)
	cell.y = clampi(cell.y, 1, grid.height - 2)
	var clamped_world := grid.cell_to_world(cell)
	clamped_world.y = WorldMacroAdapter.get_terrain_height(clamped_world.x, clamped_world.z)
	rally_points[owner_id] = clamped_world
	for pid in production.producers.keys():
		if int(production.producers[pid]["owner_id"]) == owner_id:
			production.set_rally_point(int(pid), cell)
	if owner_id == 1:
		if not _rally_flags.has(1) or not is_instance_valid(_rally_flags[1]):
			_spawn_rally_flags()
		else:
			(_rally_flags[1] as Node3D).position = clamped_world
		hud_message.emit("Gather point set")


func _gather_workers_at_campfire(owner_id: int) -> void:
	if not campfire_positions.has(owner_id):
		return
	var fire_pos: Vector3 = campfire_positions[owner_id]
	var worker_ids: Array[int] = []
	for eid in state.entities.keys():
		var rec: Dictionary = state.entities[eid]
		if int(rec.get("owner_id", -1)) == owner_id and rec.get("def_id") == &"worker":
			worker_ids.append(int(eid))
	if worker_ids.is_empty():
		return
	worker_ids.sort()
	# Arrange workers evenly in a round circle (radius ~2.7 m) around the campfire
	var radius := 2.7
	var n := worker_ids.size()
	var spd := definitions.get_unit(&"worker").speed_mps
	for i in range(n):
		var ang := (TAU * float(i)) / float(n)
		var slot_world := fire_pos + Vector3(cos(ang) * radius, 0.0, sin(ang) * radius)
		var slot_cell := grid.world_to_cell(slot_world)
		var gid := _next_group_id
		_next_group_id += 1
		var single: Array[int] = [worker_ids[i]]
		movement.issue_group_move(gid, single, slot_cell, MovementSystem.Formation.LINE, grid, state.entities, spd)


func restart() -> void:
	var current_seed := state.seed
	start_match(current_seed)
	match_restarted.emit(current_seed)


func advance_time(delta_s: float) -> int:
	if paused or state.phase != MatchState.Phase.ACTIVE:
		return 0
	if delta_s <= 0.0:
		return 0
	_accumulator_s += delta_s
	var ticks_run := 0
	while _accumulator_s + 1e-9 >= FIXED_DT_S:
		_accumulator_s = maxf(0.0, _accumulator_s - FIXED_DT_S)
		step_tick()
		ticks_run += 1
	return ticks_run


func step_tick() -> void:
	state.tick += 1
	state.sim_time_s = float(state.tick) * FIXED_DT_S

	# 1. Process queued player commands
	var ready_cmds := commands.pop_for_tick(state.tick)
	for cmd in ready_cmds:
		_execute_command(cmd)

	# 2. Step movement & sync positions across systems
	movement.step(FIXED_DT_S, grid, state.entities)
	for eid in state.entities.keys():
		var rec: Dictionary = state.entities[eid]
		if bool(rec.get("is_structure", false)):
			continue
		var pos: Vector3 = rec.get("position", Vector3.ZERO)
		var cell := grid.world_to_cell(pos)
		rec["cell"] = cell
		if economy.workers.has(eid):
			var w: Dictionary = economy.workers[eid]
			if w["state"] == EconomySystem.WorkerState.IDLE:
				w["position"] = pos
			else:
				# Economy owns moving gatherer positions
				rec["position"] = w["position"]
				rec["cell"] = grid.world_to_cell(w["position"])
		if combat.combatants.has(eid):
			combat.combatants[eid]["position"] = rec["position"]
		vision.move_observer(eid, rec["cell"])

	# 3. Step economy (gather, travel, deposit)
	var prev_wood := economy.get_stock(1, &"wood")
	economy.step(FIXED_DT_S)
	if economy.get_stock(1, &"wood") > prev_wood:
		tutorial.record_event(&"wood_deposited")
	for wid in economy.workers.keys():
		if not state.entities.has(wid):
			continue
		var w: Dictionary = economy.workers[wid]
		if w["state"] != EconomySystem.WorkerState.IDLE:
			state.entities[wid]["position"] = w["position"]
			state.entities[wid]["cell"] = grid.world_to_cell(w["position"])
			state.entities[wid]["gathering"] = (w["state"] == EconomySystem.WorkerState.GATHERING)
		else:
			state.entities[wid]["gathering"] = false

	# 4. Step active construction foundations (player 1 auto-advances when placed with >=1 worker)
	for bid in construction.foundations.keys():
		var f: Dictionary = construction.foundations[bid]
		if bool(f["finished"]):
			continue
		var workers_count := 1 if int(f["owner_id"]) == 1 else 0
		if workers_count > 0:
			var upd := construction.advance_build(bid, FIXED_DT_S, workers_count)
			if state.entities.has(bid):
				state.entities[bid]["build_stage"] = int(upd["stage"])
				state.entities[bid]["build_progress"] = float(upd["progress"])
			if bool(upd["finished"]):
				_on_building_finished(bid, upd)

	# 4b. Continuous village settler migration after a house is placed (fills up to pop_cap one by one)
	if _settler_migration_active:
		_step_settler_migration(1, FIXED_DT_S)

	# 5. Step unit production queues
	var spawned := production.step(FIXED_DT_S, grid, state)
	for ev in spawned:
		var new_id := int(ev["entity_id"])
		var oid := int(ev["owner_id"])
		var def_id: StringName = ev["def_id"]
		var cell: Vector2i = ev["cell"]
		var wpos := grid.cell_to_world(cell)
		state.entities[new_id]["cell"] = cell
		state.entities[new_id]["is_structure"] = false
		var udef := definitions.get_unit(def_id)
		if def_id == &"worker":
			economy.register_worker(new_id, oid, wpos, udef.speed_mps)
			if oid == 2:
				_assign_worker_to_nearest_source(new_id, oid, &"wood" if (new_id % 2 == 0) else &"food")
		combat.register_unit(new_id, oid, udef, wpos, def_id == &"bow")
		vision.register_observer(new_id, oid, cell, udef.sight_m)
		if oid == 1:
			_send_unit_to_rally(new_id, oid, def_id)
		entity_spawned.emit(new_id)

	# 6. Step combat & clear dead entities
	var c_res := combat.step(FIXED_DT_S)
	for dead_id in c_res["dead"]:
		_remove_entity(int(dead_id))
	if c_res["result"] != &"" and state.phase == MatchState.Phase.ACTIVE:
		state.phase = MatchState.Phase.RESULT
		match_ended.emit(c_res["result"])

	# 7. Step research & vision
	research.step(FIXED_DT_S, combat)
	vision.step_tick(state.entities, state.tick)

	# 8. Step enemy AI governor
	var west_exit: Vector2i = map_data.get("west_exit", Vector2i(18, 48))
	governor.step(FIXED_DT_S, definitions, grid, economy, construction, production, state, west_exit, _scout_targets, false)

	tick_completed.emit(state.tick, state.sim_time_s)


func issue_train(owner_id: int, unit_id: StringName) -> Dictionary:
	var udef := definitions.get_unit(unit_id)
	if udef == null:
		return {"accepted": false, "reason": "unknown_unit"}
	var producer_id := -1
	for pid in production.producers.keys():
		var p: Dictionary = production.producers[pid]
		if int(p["owner_id"]) == owner_id and (p["produces"] as Array).has(unit_id):
			producer_id = int(pid)
			break
	if producer_id < 0:
		hud_message.emit("No producer for %s" % String(unit_id))
		return {"accepted": false, "reason": "no_producer"}
	var res := production.enqueue_unit(producer_id, owner_id, udef, economy)
	if bool(res["accepted"]):
		hud_message.emit("Training %s..." % String(unit_id))
	else:
		hud_message.emit("Cannot train: %s" % String(res["reason"]))
	return res


func issue_build(owner_id: int, building_id: StringName, origin_cell: Vector2i) -> Dictionary:
	var bdef := definitions.get_building(building_id)
	if bdef == null:
		return {"placed": false, "reason": "unknown_building"}
	var bid := _next_building_id
	_next_building_id += 1
	var res := construction.place_foundation(bid, owner_id, bdef, origin_cell, 0, grid, economy, true)
	if not bool(res["placed"]):
		hud_message.emit("Cannot build: %s" % String(res["reason"]))
		return res
	var sz: Vector2i = res["size"]
	var center_cell := Vector2i(origin_cell.x + int(sz.x / 2), origin_cell.y + int(sz.y / 2))
	var wpos := grid.cell_to_world(center_cell) - Vector3(0.5,0,0.5) * grid.cell_size_m
	state.entities[bid] = {
		"id": bid,
		"def_id": building_id,
		"owner_id": owner_id,
		"position": wpos,
		"cell": center_cell,
		"is_structure": true,
		"build_stage": ConstructionSystem.Stage.STAKES,
		"build_progress": 0.0,
	}
	combat.register_structure(bid, owner_id, bdef, wpos, false)
	_send_builder(bid, owner_id, origin_cell, sz)
	vision.register_observer(bid, owner_id, center_cell, _building_sight_m(building_id))
	if owner_id == 1 and building_id == &"house":
		tutorial.record_event(&"house_placed")
		_settler_migration_active = true
		_settler_migration_timer_s = SETTLER_MIGRATION_INTERVAL_S
		_enqueue_house_settler(owner_id)
	hud_message.emit("Placed %s foundation" % String(building_id))
	entity_spawned.emit(bid)
	return {"placed": true, "building_id": bid, "cell": origin_cell}


func _step_settler_migration(owner_id: int, dt_s: float) -> void:
	if not hall_ids.has(owner_id):
		return
	var hid: int = int(hall_ids[owner_id])
	if not production.producers.has(hid):
		return
	var cur_used := production.get_pop_used(owner_id)
	var cur_res := production.get_pop_reserved(owner_id)
	var cur_cap := production.get_pop_cap(owner_id)
	if cur_used + cur_res >= cur_cap:
		return
	_settler_migration_timer_s -= dt_s
	if _settler_migration_timer_s <= 0.0:
		var q: Array = production.producers[hid]["queue"]
		if q.size() < ProductionSystem.MAX_QUEUE_SLOTS:
			_enqueue_house_settler(owner_id)
		_settler_migration_timer_s = SETTLER_MIGRATION_INTERVAL_S


func _enqueue_house_settler(owner_id: int) -> void:
	if not hall_ids.has(owner_id):
		return
	var hid: int = int(hall_ids[owner_id])
	if not production.producers.has(hid):
		return
	var p: Dictionary = production.producers[hid]
	var q: Array = p["queue"]
	if q.size() >= ProductionSystem.MAX_QUEUE_SLOTS:
		return
	var worker_def := definitions.get_unit(&"worker")
	var cur_used := production.get_pop_used(owner_id)
	var cur_res := production.get_pop_reserved(owner_id)
	var cur_cap := production.get_pop_cap(owner_id)
	if cur_used + cur_res >= cur_cap:
		return
	production.pop_reserved[owner_id] = cur_res + worker_def.pop_cost
	q.append({
		"unit_id": &"worker",
		"train_time_s": 1.5,
		"elapsed_s": 0.0,
		"pop_cost": worker_def.pop_cost,
		"paid_cost": {},
		"ready_to_spawn": false,
		"speed_mps": worker_def.speed_mps,
	})
	hud_message.emit("Settler moving to the village... (%d/%d)" % [cur_used + cur_res + 1, cur_cap])


func _send_unit_to_rally(entity_id: int, owner_id: int, def_id: StringName) -> void:
	if not rally_points.has(owner_id) or not state.entities.has(entity_id):
		return
	var rpos: Vector3 = rally_points[owner_id]
	var fire_pos: Vector3 = campfire_positions.get(owner_id, Vector3(-9999, 0, -9999))
	var target_world := rpos
	# If the gather point is still near the campfire, place unit evenly around the circle
	if rpos.distance_to(fire_pos) <= 4.5:
		var ang := fmod(float(entity_id) * 1.0472, TAU) # ~60 deg spacing
		target_world = fire_pos + Vector3(cos(ang) * 2.7, 0.0, sin(ang) * 2.7)
	else:
		var ang := fmod(float(entity_id) * 2.3999, TAU) # golden-angle spread around flag
		target_world = rpos + Vector3(cos(ang) * 1.6, 0.0, sin(ang) * 1.6)
	var target_cell := grid.world_to_cell(target_world)
	var spd := definitions.get_unit(def_id).speed_mps
	var gid := _next_group_id
	_next_group_id += 1
	var single: Array[int] = [entity_id]
	movement.issue_group_move(gid, single, target_cell, MovementSystem.Formation.LINE, grid, state.entities, spd)


static func _building_sight_m(building_id: StringName) -> float:
	match building_id:
		&"hall":
			return 36.0
		&"tower":
			return 26.0
		&"yard", &"stable", &"workshop", &"depot":
			return 22.0
		_:
			return 18.0


func find_source_near(world_pos: Vector3, radius_m: float = 2.6) -> int:
	var best_id := -1
	var best_d := radius_m
	for sid in economy.sources.keys():
		var s: Dictionary = economy.sources[sid]
		if int(s["amount"]) <= 0:
			continue
		var d := world_pos.distance_to(s["position"])
		if d <= best_d:
			best_d = d
			best_id = int(sid)
	return best_id


func find_enemy_near(owner_id: int, world_pos: Vector3, radius_m: float = 2.8) -> int:
	var best_id := -1
	var best_d := radius_m
	for eid in state.entities.keys():
		var rec: Dictionary = state.entities[eid]
		if int(rec.get("owner_id", -1)) == owner_id:
			continue
		var d := world_pos.distance_to(rec.get("position", Vector3.ZERO))
		if d <= best_d:
			best_d = d
			best_id = int(eid)
	return best_id


func _execute_command(cmd: Dictionary) -> void:
	var order_type: StringName = cmd["order_type"]
	var actors: Array = cmd["actor_ids"]
	var target_pos: Vector3 = cmd["target_pos"]
	var target_eid: int = int(cmd["target_entity_id"])
	var issuer_id: int = int(cmd["issuer_id"])

	for actor in actors:
		if state.entities.has(actor): state.entities[actor].erase("building_site")
	if order_type == &"gather":
		for aid in actors:
			if economy.workers.has(aid) and economy.assign_gather(int(aid), target_eid):
				if economy.sources[target_eid]["kind"] == &"wood":
					tutorial.record_event(&"tree_selected")
		return

	if order_type == &"attack":
		for aid in actors:
			combat.set_target(int(aid), target_eid)
		return

	if order_type == &"stop" or order_type == &"hold":
		for aid in actors:
			combat.set_target(int(aid), -1)
			if economy.workers.has(aid):
				economy.cancel_task(aid)
		return

	if order_type == &"move" or order_type == &"attack_move":
		var unit_ids: Array[int] = []
		for aid in actors:
			var id_int := int(aid)
			if state.entities.has(id_int) and not bool(state.entities[id_int].get("is_structure", false)):
				unit_ids.append(id_int)
				if economy.workers.has(id_int):
					economy.cancel_task(id_int)
				combat.set_target(id_int, -1)
		if not unit_ids.is_empty():
			var goal_cell := grid.world_to_cell(target_pos)
			var gid := _next_group_id
			_next_group_id += 1
			movement.issue_group_move(gid, unit_ids, goal_cell, MovementSystem.Formation.LINE, grid, state.entities, 3.0)


func _send_builder(bid: int, owner: int, origin: Vector2i, size: Vector2i) -> void:
	var nearest := INF
	var builder := -1
	var target := Vector2i.ZERO
	for wid in economy.workers:
		var w: Dictionary = economy.workers[wid]
		if w.owner_id != owner or w.state != EconomySystem.WorkerState.IDLE or state.entities[wid].has("building_site"):
			continue
		if not movement.get_unit_state(wid).get("arrived",true):
			continue
		for edge in [Vector2i(size.x/2,size.y+1),Vector2i(-2,size.y/2),Vector2i(size.x+1,size.y/2),Vector2i(size.x/2,-2)]:
			var point: Vector2i = origin+edge
			var distance: float = w.position.distance_to(grid.cell_to_world(point))
			if distance < nearest and grid.is_walkable(point):
				nearest = distance
				builder = wid
				target = point
	if builder < 0: return
	var ids: Array[int] = [builder]
	var result := movement.issue_group_move(_next_group_id,ids,target,MovementSystem.Formation.LINE,grid,state.entities,2.2)
	_next_group_id += 1
	if result.accepted:
		state.entities[builder]["building_site"] = bid


func _release_builders(bid: int) -> void:
	for wid in economy.workers:
		if state.entities[wid].get("building_site",-1) == bid:
			state.entities[wid].erase("building_site")


func _on_building_finished(building_id: int, f: Dictionary) -> void:
	var did: StringName = f["def_id"]
	var oid := int(f["owner_id"])
	var origin: Vector2i = f["origin"]
	var sz: Vector2i = f["size"]
	var bdef := definitions.get_building(did)
	var center_pos := grid.cell_to_world(origin)
	_release_builders(building_id)
	if did == &"plot":
		economy.register_source(building_id,&"food",250,state.entities[building_id].position,1)
		economy.sources[building_id]["activity"] = "Farm"
	if did == &"depot":
		economy.register_depot(building_id, oid, center_pos)
	if did == &"house":
		production.set_player_pop(oid, production.get_pop_used(oid), production.get_pop_cap(oid) + bdef.pop_provided)
	if not bdef.produces.is_empty():
		production.register_producer(building_id, oid, origin, sz, bdef.produces, origin + Vector2i(sz.x + 1, 1))
	hud_message.emit("%s complete!" % String(did).capitalize())


func _remove_entity(entity_id: int) -> void:
	vision.remove_observer_immediately(entity_id)
	if economy.workers.has(entity_id):
		economy.cancel_task(entity_id)
	economy.workers.erase(entity_id)
	if construction.foundations.has(entity_id):
		_release_builders(entity_id)
		if economy.sources.get(entity_id,{}).get("activity","") == "Farm":
			economy.sources.erase(entity_id)
	production.destroy_producer(entity_id)
	if construction.foundations.has(entity_id):
		construction.destroy_foundation(entity_id, grid)
	state.entities.erase(entity_id)
	entity_removed.emit(entity_id)


func _assign_initial_ai_workers() -> void:
	var idx := 0
	for wid in economy.workers.keys():
		if int(economy.workers[wid]["owner_id"]) == 2:
			_assign_worker_to_nearest_source(int(wid), 2, &"food" if idx < 3 else &"wood")
			idx += 1


func _assign_worker_to_nearest_source(worker_id: int, owner_id: int, kind: StringName) -> void:
	if not economy.workers.has(worker_id):
		return
	var pos: Vector3 = economy.workers[worker_id]["position"]
	var best_sid := -1
	var best_d := INF
	for sid in economy.sources.keys():
		var s: Dictionary = economy.sources[sid]
		if s["kind"] != kind or int(s["amount"]) <= 0:
			continue
		if (s["claimants"] as Array).size() >= int(s["max_slots"]):
			continue
		var d := pos.distance_to(s["position"])
		if d < best_d:
			best_d = d
			best_sid = int(sid)
	if best_sid >= 0:
		economy.assign_gather(worker_id, best_sid)
