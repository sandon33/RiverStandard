class_name MatchState
extends RefCounted

## Mutable per-match simulation state.
## Restart resets all runtime counters and entity IDs while preserving the seed.

enum Phase {
	SETUP,
	LOADING,
	ACTIVE,
	PAUSED,
	RESULT,
	REVIEW,
}

var seed: int = 41
var tick: int = 0
var sim_time_s: float = 0.0
var next_entity_id: int = 1
var phase: Phase = Phase.SETUP
var entities: Dictionary = {}
var command_log: Array = []


func reset(new_seed: int) -> void:
	seed = new_seed
	tick = 0
	sim_time_s = 0.0
	next_entity_id = 1
	phase = Phase.ACTIVE
	entities.clear()
	command_log.clear()


func allocate_entity_id() -> int:
	var id := next_entity_id
	next_entity_id += 1
	return id


func register_entity(def_id: StringName, owner_id: int, extra: Dictionary = {}) -> int:
	var id := allocate_entity_id()
	var record := {
		"id": id,
		"def_id": def_id,
		"owner_id": owner_id,
	}
	for k in extra.keys():
		record[k] = extra[k]
	entities[id] = record
	return id
