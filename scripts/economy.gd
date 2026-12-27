class_name EconomySystem
extends RefCounted

## Resource gathering, interaction slot reservation, fractional cargo accumulation,
## single-transaction deposits, and depot-removal redirection (docs/balancing.md & gameplay.md).

const CARRY_CAPACITY: int = 10
const RETARGET_RADIUS_M: float = 12.0

const GATHER_RATE_PER_SEC: Dictionary = {
	&"food": 1.0,
	&"wood": 1.0,
	&"stone": 0.8,
	&"gold": 0.5,
	&"copper": 0.65,
	&"iron": 0.6,
	&"sulfur": 0.55,
}

enum WorkerState {
	IDLE = 0,
	TO_SOURCE = 1,
	GATHERING = 2,
	TO_DEPOT = 3,
}

var sources: Dictionary = {} # source_id -> {id, kind, amount, position, max_slots, claimants: Array[int]}
var depots: Dictionary = {} # depot_id -> {id, owner_id, position, active: bool}
var stocks: Dictionary = {} # owner_id -> {food, wood, stone, gold}
var workers: Dictionary = {} # worker_id -> state dict
var deposited_events: int = 0
var _seen_receipts: Dictionary = {} # receipt_key -> true


var navigation: NavGrid
var _routes := {}

func clear() -> void:
	_routes.clear()
	sources.clear()
	depots.clear()
	stocks.clear()
	workers.clear()
	deposited_events = 0
	_seen_receipts.clear()


func init_player_stock(owner_id: int, food: int = 200, wood: int = 180, stone: int = 50, gold: int = 0) -> void:
	stocks[owner_id] = {
		&"food": food,
		&"wood": wood,
		&"stone": stone,
		&"gold": gold,
		&"copper": 0,
		&"iron": 0,
		&"sulfur": 0,
	}


func get_stock(owner_id: int, kind: StringName) -> int:
	if not stocks.has(owner_id):
		return 0
	return int(stocks[owner_id].get(kind, 0))


func register_source(source_id: int, kind: StringName, amount: int, position: Vector3, max_slots: int = 2) -> void:
	sources[source_id] = {
		"id": source_id,
		"kind": kind,
		"amount": amount,
		"position": position,
		"max_slots": max_slots,
		"claimants": [] as Array[int],
	}


func register_depot(depot_id: int, owner_id: int, position: Vector3) -> void:
	depots[depot_id] = {
		"id": depot_id,
		"owner_id": owner_id,
		"position": position,
		"active": true,
	}


func remove_depot(depot_id: int) -> int:
	if not depots.has(depot_id):
		return 0
	depots.erase(depot_id)
	var redirected := 0
	for wid in workers.keys():
		var w: Dictionary = workers[wid]
		if int(w["depot_id"]) == depot_id:
			var next_depot := _find_nearest_depot(int(w["owner_id"]), w["position"])
			w["depot_id"] = next_depot
			if next_depot < 0 and w["state"] == WorkerState.TO_DEPOT:
				# Retain cargo intact and wait idle until a depot exists
				w["state"] = WorkerState.IDLE
			elif w["state"] == WorkerState.TO_DEPOT:
				redirected += 1
	return redirected


func register_worker(worker_id: int, owner_id: int, position: Vector3, speed_mps: float = 3.0) -> void:
	if not stocks.has(owner_id):
		init_player_stock(owner_id, 0, 0, 0, 0)
	workers[worker_id] = {
		"id": worker_id,
		"owner_id": owner_id,
		"position": position,
		"speed_mps": speed_mps,
		"state": WorkerState.IDLE,
		"source_id": -1,
		"depot_id": -1,
		"cargo_kind": &"",
		"cargo": 0.0,
		"trip_seq": 0,
	}


func assign_gather(worker_id: int, source_id: int) -> bool:
	if not workers.has(worker_id) or not sources.has(source_id):
		return false
	var w: Dictionary = workers[worker_id]
	var s: Dictionary = sources[source_id]
	if int(s["amount"]) <= 0:
		return false

	# Switching resource type requires depositing first
	var new_kind: StringName = s["kind"]
	if float(w["cargo"]) > 0.0 and w["cargo_kind"] != &"" and w["cargo_kind"] != new_kind:
		var dep := _find_nearest_depot(int(w["owner_id"]), w["position"])
		if dep >= 0:
			w["depot_id"] = dep
			w["state"] = WorkerState.TO_DEPOT
		return false

	var claimants: Array = s["claimants"]
	if not claimants.has(worker_id):
		if claimants.size() >= int(s["max_slots"]):
			return false
		_release_worker_slot(worker_id)
		var slot := 0
		for other in claimants:
			if int(workers[other].get("slot",0)) == 0:
				slot = 1
		w["slot"] = slot
		claimants.append(worker_id)

	w["source_id"] = source_id
	w["cargo_kind"] = new_kind
	w["state"] = WorkerState.TO_SOURCE
	return true


func deposit_once(worker_id: int, receipt_seq: int) -> bool:
	if not workers.has(worker_id):
		return false
	var receipt_key := "%d:%d" % [worker_id, receipt_seq]
	if _seen_receipts.has(receipt_key):
		return false
	var w: Dictionary = workers[worker_id]
	var amount_int := int(floor(float(w["cargo"]) + 1e-6))
	if amount_int <= 0:
		return false
	var owner_id := int(w["owner_id"])
	var kind: StringName = w["cargo_kind"]
	if not stocks.has(owner_id):
		init_player_stock(owner_id, 0, 0, 0, 0)
	stocks[owner_id][kind] = int(stocks[owner_id].get(kind, 0)) + amount_int
	w["cargo"] = maxf(0.0, float(w["cargo"]) - float(amount_int))
	_seen_receipts[receipt_key] = true
	deposited_events += 1
	return true


func step(dt_s: float) -> void:
	for wid in workers.keys():
		var w: Dictionary = workers[wid]
		var state: WorkerState = w["state"] as WorkerState
		if state == WorkerState.IDLE:
			continue

		var pos: Vector3 = w["position"]
		var speed: float = float(w["speed_mps"])

		if state == WorkerState.TO_SOURCE:
			var sid := int(w["source_id"])
			if not sources.has(sid) or int(sources[sid]["amount"]) <= 0:
				_handle_source_depleted(wid)
				continue
			var target: Vector3 = sources[sid]["position"]
			var spots: Array = sources[sid].get("work_spots", [])
			if spots.size() == 2:
				target = spots[int(w.get("slot",0))]
			var move_res := _travel(wid, pos, target, speed * dt_s)
			w["position"] = move_res["pos"]
			if bool(move_res["arrived"]):
				w["state"] = WorkerState.GATHERING

		elif state == WorkerState.GATHERING:
			var sid := int(w["source_id"])
			if not sources.has(sid) or int(sources[sid]["amount"]) <= 0:
				_handle_source_depleted(wid)
				continue
			var s: Dictionary = sources[sid]
			var kind: StringName = s["kind"]
			var rate := float(GATHER_RATE_PER_SEC.get(kind, 1.0))
			var room := float(CARRY_CAPACITY) - float(w["cargo"])
			var avail := float(s["amount"]) - float(s.get("fraction_taken",0.0))
			var gained := minf(rate * dt_s, minf(room, avail))
			w["cargo"] = float(w["cargo"]) + gained
			# Preserve fractional work; only subtract whole units when reached
			var new_avail := maxf(0.0, avail - gained)
			s["amount"] = int(ceil(new_avail - 1e-6)) if new_avail > 1e-6 else 0
			s["fraction_taken"] = maxf(0.0,float(s["amount"])-new_avail)
			if float(w["cargo"]) + 1e-6 >= float(CARRY_CAPACITY) or int(s["amount"]) <= 0:
				var dep := _find_nearest_depot(int(w["owner_id"]), w["position"])
				if dep >= 0:
					w["depot_id"] = dep
					w["state"] = WorkerState.TO_DEPOT
				else:
					w["state"] = WorkerState.IDLE
				if int(s["amount"]) <= 0:
					_release_all_claimants(sid)

		elif state == WorkerState.TO_DEPOT:
			var did := int(w["depot_id"])
			if not depots.has(did):
				did = _find_nearest_depot(int(w["owner_id"]), w["position"])
				w["depot_id"] = did
				if did < 0:
					w["state"] = WorkerState.IDLE
					continue
			var target: Vector3 = depots[did]["position"]
			var move_res := _travel(wid, pos, target, speed * dt_s)
			w["position"] = move_res["pos"]
			if bool(move_res["arrived"]):
				w["trip_seq"] = int(w["trip_seq"]) + 1
				deposit_once(wid, int(w["trip_seq"]))
				var sid := int(w["source_id"])
				if sources.has(sid) and int(sources[sid]["amount"]) > 0:
					w["state"] = WorkerState.TO_SOURCE
				else:
					_handle_source_depleted(wid)


func _handle_source_depleted(worker_id: int) -> void:
	var w: Dictionary = workers[worker_id]
	var kind: StringName = w["cargo_kind"]
	var pos: Vector3 = w["position"]
	_release_worker_slot(worker_id)
	var best_sid := -1
	var best_dist := RETARGET_RADIUS_M
	for sid in sources.keys():
		var s: Dictionary = sources[sid]
		if s["kind"] != kind or int(s["amount"]) <= 0:
			continue
		if (s["claimants"] as Array).size() >= int(s["max_slots"]):
			continue
		var d := pos.distance_to(s["position"])
		if d <= best_dist:
			best_dist = d
			best_sid = int(sid)
	if best_sid >= 0:
		assign_gather(worker_id, best_sid)
	elif float(w["cargo"]) >= 1.0:
		var dep := _find_nearest_depot(int(w["owner_id"]), pos)
		w["depot_id"] = dep
		w["state"] = WorkerState.TO_DEPOT if dep >= 0 else WorkerState.IDLE
	else:
		w["source_id"] = -1
		w["state"] = WorkerState.IDLE


func _find_nearest_depot(owner_id: int, pos: Vector3) -> int:
	var best_id := -1
	var best_dist := INF
	for did in depots.keys():
		var d: Dictionary = depots[did]
		if int(d["owner_id"]) != owner_id or not bool(d["active"]):
			continue
		var dist := pos.distance_to(d["position"])
		if dist < best_dist:
			best_dist = dist
			best_id = int(did)
	return best_id


func cancel_task(worker_id: int) -> void:
	_release_worker_slot(worker_id)
	workers[worker_id]["source_id"] = -1
	workers[worker_id]["state"] = WorkerState.IDLE


func _release_worker_slot(worker_id: int) -> void:
	for sid in sources.keys():
		var claimants: Array = sources[sid]["claimants"]
		if claimants.has(worker_id):
			claimants.erase(worker_id)


func _release_all_claimants(source_id: int) -> void:
	if not sources.has(source_id):
		return
	var claimants: Array = sources[source_id]["claimants"]
	claimants.clear()


func _travel(wid: int, pos: Vector3, target: Vector3, budget: float) -> Dictionary:
	if navigation == null:
		return _move_toward(pos, target, budget)
	var route: Dictionary = _routes.get(wid, {})
	if route.get("target") != target or route.get("revision") != navigation.passability_revision or route.get("last") != pos:
		var start := navigation.world_to_cell(pos)
		var goal := navigation.world_to_cell(target)
		# Depots take deliveries at their nearest accessible edge.
		if navigation.is_reserved(goal):
			route.erase("edge")
			var nearest := INF
			for direction in NavGrid.DIRS_8:
				var edge := goal
				while navigation.is_in_bounds(edge) and navigation.is_reserved(edge):
					edge += direction
				if navigation.is_walkable(edge) and edge.distance_to(start) < nearest:
					nearest = edge.distance_to(start)
					route["edge"] = edge
			goal = route.get("edge", goal)
		route = {"target":target, "revision":navigation.passability_revision,
			"path":navigation.find_path(start, goal), "index":0, "last":pos}
		_routes[wid] = route
	if route.path.is_empty():
		return {"pos":pos, "arrived":false}
	while route.index < route.path.size():
		var waypoint := navigation.cell_to_world(route.path[route.index])
		var step := _move_toward(pos, waypoint, budget)
		budget -= pos.distance_to(step.pos)
		pos = step.pos
		route.last = pos
		if not step.arrived:
			return step
		route.index += 1
	_routes.erase(wid)
	return {"pos":pos, "arrived":true}


static func _move_toward(pos: Vector3, target: Vector3, max_step: float) -> Dictionary:
	var delta := Vector3(target.x - pos.x, 0.0, target.z - pos.z)
	var dist := delta.length()
	if dist <= max_step + 1e-6:
		return {"pos": Vector3(target.x, pos.y, target.z), "arrived": true}
	return {"pos": pos + delta.normalized() * max_step, "arrived": false}
