class_name SnapshotStore
extends RefCounted

## Basic MVP snapshot save/load slots (JSON, integer resource quantities).
## Full migration & backup recovery follow in Phase 19.

const SAVE_DIR := "user://saves"
const SCHEMA_VERSION: int = 1


static func slot_path(slot_index: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot_index]


static func capture_snapshot(
	state: MatchState,
	eco: EconomySystem,
	prod: ProductionSystem,
	research: ResearchSystem
) -> Dictionary:
	var stocks_out: Dictionary = {}
	for oid in eco.stocks.keys():
		var st: Dictionary = eco.stocks[oid]
		stocks_out[str(oid)] = {
			"food": int(st.get(&"food", 0)),
			"wood": int(st.get(&"wood", 0)),
			"stone": int(st.get(&"stone", 0)),
			"gold": int(st.get(&"gold", 0)),
			"iron": int(st.get(&"iron", 0)),
			"copper": int(st.get(&"copper", 0)),
			"sulfur": int(st.get(&"sulfur", 0)),
		}

	var pop_out: Dictionary = {}
	for oid in prod.pop_cap.keys():
		pop_out[str(oid)] = {
			"used": prod.get_pop_used(int(oid)),
			"reserved": prod.get_pop_reserved(int(oid)),
			"cap": prod.get_pop_cap(int(oid)),
		}

	return {
		"schema_version": SCHEMA_VERSION,
		"seed": state.seed,
		"tick": state.tick,
		"sim_time_s": state.sim_time_s,
		"next_entity_id": state.next_entity_id,
		"entity_count": state.entities.size(),
		"stocks": stocks_out,
		"pop": pop_out,
		"research": research.serialize() if research != null else {},
	}


static func save_slot(slot_index: int, snapshot: Dictionary) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path := slot_path(slot_index)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"saved": false, "reason": "open_failed", "path": path}
	f.store_string(JSON.stringify(snapshot, "\t"))
	f.close()
	return {"saved": true, "reason": "ok", "path": path}


static func load_slot(slot_index: int) -> Dictionary:
	var path := slot_path(slot_index)
	if not FileAccess.file_exists(path):
		return {"loaded": false, "reason": "missing_file", "data": {}}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"loaded": false, "reason": "open_failed", "data": {}}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"loaded": false, "reason": "invalid_json", "data": {}}
	var d: Dictionary = parsed
	if not d.has("schema_version") or not d.has("tick") or not d.has("stocks"):
		return {"loaded": false, "reason": "missing_required_fields", "data": {}}
	return {"loaded": true, "reason": "ok", "data": d}


static func apply_snapshot(
	data: Dictionary,
	state: MatchState,
	eco: EconomySystem,
	prod: ProductionSystem,
	research: ResearchSystem,
	combat: CombatSystem
) -> bool:
	if not data.has("seed") or not data.has("tick") or not data.has("stocks"):
		return false
	state.seed = int(data["seed"])
	state.tick = int(data["tick"])
	state.sim_time_s = float(data.get("sim_time_s", float(state.tick) * 0.05))
	state.next_entity_id = int(data.get("next_entity_id", state.next_entity_id))

	var stocks_in: Dictionary = data["stocks"]
	for k in stocks_in.keys():
		var oid := int(k)
		var st: Dictionary = stocks_in[k]
		eco.init_player_stock(
			oid,
			int(st.get("food", 0)),
			int(st.get("wood", 0)),
			int(st.get("stone", 0)),
			int(st.get("gold", 0))
		)
		for ore in [&"iron", &"copper", &"sulfur"]:
			eco.stocks[oid][ore] = int(st.get(ore, 0))

	var pop_in: Dictionary = data.get("pop", {})
	for k in pop_in.keys():
		var oid := int(k)
		var pd: Dictionary = pop_in[k]
		prod.set_player_pop(oid, int(pd.get("used", 0)), int(pd.get("cap", 10)))
		prod.pop_reserved[oid] = int(pd.get("reserved", 0))

	if research != null and data.has("research"):
		research.deserialize(data["research"], combat)

	return true
