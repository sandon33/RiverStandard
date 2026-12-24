class_name CommandQueue
extends RefCounted

## Deterministic command queue matching docs/architecture.md.
## Rejects duplicate sequences per issuer and foreign actor IDs.

var _pending: Array[Dictionary] = []
var _seen_sequences: Dictionary = {} # issuer_id -> Dictionary[int, bool]


func clear() -> void:
	_pending.clear()
	_seen_sequences.clear()


func enqueue(
	tick: int,
	issuer_id: int,
	sequence: int,
	actor_ids: Array[int],
	order_type: StringName,
	target_pos: Vector3,
	target_entity_id: int,
	entities: Dictionary
) -> Dictionary:
	if sequence <= 0:
		return {"accepted": false, "reason": "invalid_sequence"}

	var issuer_seen: Dictionary = _seen_sequences.get(issuer_id, {})
	if issuer_seen.has(sequence):
		return {"accepted": false, "reason": "duplicate_sequence"}

	var valid_actors: Array[int] = []
	for aid in actor_ids:
		if not entities.has(aid):
			return {"accepted": false, "reason": "unknown_actor"}
		var rec: Dictionary = entities[aid]
		if int(rec.get("owner_id", -1)) != issuer_id:
			return {"accepted": false, "reason": "foreign_actor"}
		valid_actors.append(aid)

	if valid_actors.is_empty():
		return {"accepted": false, "reason": "empty_actors"}

	issuer_seen[sequence] = true
	_seen_sequences[issuer_id] = issuer_seen

	var cmd := {
		"tick": tick,
		"issuer_id": issuer_id,
		"sequence": sequence,
		"actor_ids": valid_actors,
		"order_type": order_type,
		"target_pos": target_pos,
		"target_entity_id": target_entity_id,
	}
	_pending.append(cmd)
	_pending.sort_custom(_sort_commands)
	return {"accepted": true, "reason": "ok", "command": cmd}


func pop_for_tick(tick: int) -> Array[Dictionary]:
	var ready: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for cmd in _pending:
		if int(cmd["tick"]) <= tick:
			ready.append(cmd)
		else:
			remaining.append(cmd)
	_pending = remaining
	return ready


func pending_count() -> int:
	return _pending.size()


static func _sort_commands(a: Dictionary, b: Dictionary) -> bool:
	if int(a["tick"]) != int(b["tick"]):
		return int(a["tick"]) < int(b["tick"])
	if int(a["issuer_id"]) != int(b["issuer_id"]):
		return int(a["issuer_id"]) < int(b["issuer_id"])
	return int(a["sequence"]) < int(b["sequence"])
