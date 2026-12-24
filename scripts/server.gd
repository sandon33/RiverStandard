class_name ServerHost
extends RefCounted

## Host-authoritative two-player simulation gateway (docs/networking.md).
## Enforces ownership, cost, duplicate-sequence idempotency, filtered vision
## snapshots, and 60-second reconnect slot reservation.

const RECONNECT_WINDOW_S: float = 60.0
const CONTENT_VERSION := "0.1.20"

var clients: Dictionary = {} # player_id -> {connected, disconnected_at_s, last_seq, team}
var seen_sequences: Dictionary = {} # player_id -> Dictionary[int, Dictionary (cached ack)]
var _sim_time_s: float = 0.0


func clear() -> void:
	clients.clear()
	seen_sequences.clear()
	_sim_time_s = 0.0


func register_client(player_id: int, team: int, content_version: String = CONTENT_VERSION) -> Dictionary:
	if content_version != CONTENT_VERSION:
		return {"joined": false, "reason": "version_mismatch"}
	clients[player_id] = {
		"connected": true,
		"disconnected_at_s": -1.0,
		"last_seq": 0,
		"team": team,
	}
	seen_sequences[player_id] = {}
	return {"joined": true, "reason": "ok"}


func disconnect_client(player_id: int) -> void:
	if not clients.has(player_id):
		return
	clients[player_id]["connected"] = false
	clients[player_id]["disconnected_at_s"] = _sim_time_s


func advance_time(dt_s: float) -> void:
	_sim_time_s += dt_s


func reconnect_client(
	player_id: int,
	vis: VisionSystem,
	entities: Dictionary,
	current_tick: int
) -> Dictionary:
	if not clients.has(player_id):
		return {"rejoined": false, "reason": "unknown_client"}
	var c: Dictionary = clients[player_id]
	if bool(c["connected"]):
		return {"rejoined": true, "reason": "already_connected", "last_seq": int(c["last_seq"]), "snapshot": vis.get_permitted_view(player_id, entities, current_tick)}
	var elapsed := _sim_time_s - float(c["disconnected_at_s"])
	if elapsed > RECONNECT_WINDOW_S:
		return {"rejoined": false, "reason": "slot_expired"}
	c["connected"] = true
	c["disconnected_at_s"] = -1.0
	return {
		"rejoined": true,
		"reason": "ok",
		"last_seq": int(c["last_seq"]),
		"snapshot": vis.get_permitted_view(player_id, entities, current_tick),
	}


func submit_order(
	player_id: int,
	sequence: int,
	actor_ids: Array[int],
	cost: Dictionary,
	entities: Dictionary,
	eco: EconomySystem
) -> Dictionary:
	if not clients.has(player_id) or not bool(clients[player_id]["connected"]):
		return {"accepted": false, "reason": "not_connected", "duplicate": false}

	# Idempotency: repeated sequence returns cached ack without charging again
	var seen: Dictionary = seen_sequences[player_id]
	if seen.has(sequence):
		var cached: Dictionary = seen[sequence].duplicate()
		cached["duplicate"] = true
		return cached

	for aid in actor_ids:
		if not entities.has(aid) or int(entities[aid].get("owner_id", -1)) != player_id:
			var rej := {"accepted": false, "reason": "foreign_actor", "duplicate": false}
			seen[sequence] = rej
			return rej

	for rk in cost.keys():
		if eco.get_stock(player_id, StringName(rk)) < int(cost[rk]):
			var rej := {"accepted": false, "reason": "insufficient_%s" % String(rk), "duplicate": false}
			seen[sequence] = rej
			return rej

	for rk in cost.keys():
		var k := StringName(rk)
		eco.stocks[player_id][k] = eco.get_stock(player_id, k) - int(cost[rk])

	var c: Dictionary = clients[player_id]
	c["last_seq"] = maxi(int(c["last_seq"]), sequence)
	var ack := {"accepted": true, "reason": "ok", "sequence": sequence, "duplicate": false}
	seen[sequence] = ack
	return ack
