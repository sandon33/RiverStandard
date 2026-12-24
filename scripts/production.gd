class_name ProductionSystem
extends RefCounted

## Unit production queues, population/cost escrow, cancel refunds, blocked-exit hold,
## and rally-point dispatch (docs/gameplay.md, balancing.md, architecture.md).

const MAX_QUEUE_SLOTS: int = 5
const MAX_POP_CAP: int = 100

var producers: Dictionary = {} # producer_id -> state dict
var pop_used: Dictionary = {} # owner_id -> int
var pop_reserved: Dictionary = {} # owner_id -> int
var pop_cap: Dictionary = {} # owner_id -> int


func clear() -> void:
	producers.clear()
	pop_used.clear()
	pop_reserved.clear()
	pop_cap.clear()


func set_player_pop(owner_id: int, used: int, cap: int) -> void:
	pop_used[owner_id] = maxi(0, used)
	pop_cap[owner_id] = clampi(cap, 0, MAX_POP_CAP)
	if not pop_reserved.has(owner_id):
		pop_reserved[owner_id] = 0


func get_pop_used(owner_id: int) -> int:
	return int(pop_used.get(owner_id, 0))


func get_pop_reserved(owner_id: int) -> int:
	return int(pop_reserved.get(owner_id, 0))


func get_pop_cap(owner_id: int) -> int:
	return int(pop_cap.get(owner_id, 0))


func register_producer(
	producer_id: int,
	owner_id: int,
	origin: Vector2i,
	size: Vector2i,
	produces: Array[StringName],
	rally_cell: Vector2i
) -> void:
	producers[producer_id] = {
		"id": producer_id,
		"owner_id": owner_id,
		"origin": origin,
		"size": size,
		"produces": produces.duplicate(),
		"rally_cell": rally_cell,
		"queue": [] as Array[Dictionary],
		"blocked_exit": false,
		"spawned_count": 0,
	}


func set_rally_point(producer_id: int, rally_cell: Vector2i) -> bool:
	if not producers.has(producer_id):
		return false
	producers[producer_id]["rally_cell"] = rally_cell
	return true


func enqueue_unit(
	producer_id: int,
	owner_id: int,
	unit_def: UnitDef,
	eco: EconomySystem
) -> Dictionary:
	if not producers.has(producer_id):
		return {"accepted": false, "reason": "unknown_producer"}
	var p: Dictionary = producers[producer_id]
	if int(p["owner_id"]) != owner_id:
		return {"accepted": false, "reason": "foreign_producer"}
	if unit_def == null:
		return {"accepted": false, "reason": "unknown_unit"}
	if not (p["produces"] as Array).has(unit_def.id):
		return {"accepted": false, "reason": "cannot_produce_unit"}

	var q: Array = p["queue"]
	if q.size() >= MAX_QUEUE_SLOTS:
		return {"accepted": false, "reason": "queue_full"}

	var available_pop := get_pop_cap(owner_id) - (get_pop_used(owner_id) + get_pop_reserved(owner_id))
	if available_pop < unit_def.pop_cost:
		return {"accepted": false, "reason": "insufficient_population"}

	for res_key in unit_def.cost.keys():
		var need := int(unit_def.cost[res_key])
		if eco.get_stock(owner_id, StringName(res_key)) < need:
			return {"accepted": false, "reason": "insufficient_%s" % String(res_key)}

	# Charge cost & reserve population atomically
	for res_key in unit_def.cost.keys():
		var k := StringName(res_key)
		eco.stocks[owner_id][k] = eco.get_stock(owner_id, k) - int(unit_def.cost[res_key])
	pop_reserved[owner_id] = get_pop_reserved(owner_id) + unit_def.pop_cost

	q.append({
		"unit_id": unit_def.id,
		"train_time_s": maxf(0.05, unit_def.train_time_s),
		"elapsed_s": 0.0,
		"pop_cost": unit_def.pop_cost,
		"paid_cost": unit_def.cost.duplicate(true),
		"ready_to_spawn": false,
		"speed_mps": unit_def.speed_mps,
	})
	return {"accepted": true, "reason": "ok", "queue_size": q.size()}


func cancel_slot(producer_id: int, slot_index: int, eco: EconomySystem) -> Dictionary:
	if not producers.has(producer_id):
		return {"cancelled": false, "reason": "unknown_producer", "refund": {}}
	var p: Dictionary = producers[producer_id]
	var q: Array = p["queue"]
	if slot_index < 0 or slot_index >= q.size():
		return {"cancelled": false, "reason": "invalid_slot", "refund": {}}

	var item: Dictionary = q[slot_index]
	q.remove_at(slot_index)
	var owner_id := int(p["owner_id"])
	pop_reserved[owner_id] = maxi(0, get_pop_reserved(owner_id) - int(item["pop_cost"]))

	var refund: Dictionary = {}
	var paid: Dictionary = item["paid_cost"]
	var frac := 1.0
	if slot_index == 0 and float(item["elapsed_s"]) > 0.0:
		frac = maxf(0.0, 1.0 - float(item["elapsed_s"]) / float(item["train_time_s"]))

	for res_key in paid.keys():
		var k := StringName(res_key)
		var amount := int(floor(float(int(paid[res_key])) * frac + 1e-6))
		if amount > 0:
			refund[k] = amount
			eco.stocks[owner_id][k] = eco.get_stock(owner_id, k) + amount

	if q.is_empty():
		p["blocked_exit"] = false
	return {"cancelled": true, "reason": "ok", "refund": refund}


func destroy_producer(producer_id: int) -> void:
	if not producers.has(producer_id):
		return
	var p: Dictionary = producers[producer_id]
	var owner_id := int(p["owner_id"])
	var q: Array = p["queue"]
	var release_pop := 0
	for item in q:
		release_pop += int(item["pop_cost"])
	pop_reserved[owner_id] = maxi(0, get_pop_reserved(owner_id) - release_pop)
	producers.erase(producer_id)


func step(dt_s: float, grid: NavGrid, state: MatchState) -> Array[Dictionary]:
	var spawned_events: Array[Dictionary] = []

	for pid in producers.keys():
		var p: Dictionary = producers[pid]
		var q: Array = p["queue"]
		if q.is_empty():
			p["blocked_exit"] = false
			continue

		var head: Dictionary = q[0]
		if not bool(head["ready_to_spawn"]):
			head["elapsed_s"] = minf(float(head["train_time_s"]), float(head["elapsed_s"]) + dt_s)
			if float(head["elapsed_s"]) + 1e-6 >= float(head["train_time_s"]):
				head["ready_to_spawn"] = true

		if bool(head["ready_to_spawn"]):
			var exit_cell := _find_legal_exit_cell(p["origin"], p["size"], p["rally_cell"], grid)
			if exit_cell.x < 0:
				# Surrounded: retain paid order and flag blocked exit
				p["blocked_exit"] = true
				continue

			p["blocked_exit"] = false
			q.remove_at(0)
			var owner_id := int(p["owner_id"])
			var pcost := int(head["pop_cost"])
			pop_reserved[owner_id] = maxi(0, get_pop_reserved(owner_id) - pcost)
			pop_used[owner_id] = get_pop_used(owner_id) + pcost

			var world_pos := grid.cell_to_world(exit_cell)
			var eid := state.register_entity(head["unit_id"], owner_id, {
				"position": world_pos,
				"speed_mps": float(head["speed_mps"]),
				"rally_cell": p["rally_cell"],
			})
			p["spawned_count"] = int(p["spawned_count"]) + 1
			spawned_events.append({
				"entity_id": eid,
				"producer_id": pid,
				"owner_id": owner_id,
				"def_id": head["unit_id"],
				"cell": exit_cell,
				"rally_cell": p["rally_cell"],
			})

	return spawned_events


static func _find_legal_exit_cell(
	origin: Vector2i,
	size: Vector2i,
	rally_cell: Vector2i,
	grid: NavGrid
) -> Vector2i:
	var best_cell := Vector2i(-1, -1)
	var best_dist := INF
	for dy in range(-1, size.y + 1):
		for dx in range(-1, size.x + 1):
			# Perimeter only (skip interior footprint cells)
			if dx >= 0 and dx < size.x and dy >= 0 and dy < size.y:
				continue
			var c := Vector2i(origin.x + dx, origin.y + dy)
			if not grid.is_walkable(c):
				continue
			var d := Vector2(c - rally_cell).length_squared()
			if d < best_dist:
				best_dist = d
				best_cell = c
	return best_cell
