class_name ResearchSystem
extends RefCounted

## Settlement-age doctrine research with mutual exclusion, cancellation,
## idempotent once-only modifier application, and save/load serialization
## (docs/civilizations.md).

var defs: Dictionary = {} # StringName -> DoctrineDef
var player_state: Dictionary = {} # owner_id -> {pending, elapsed_s, completed, locked_groups, applied_mods}


func _init() -> void:
	load_default_doctrines()


func load_default_doctrines() -> void:
	defs = {}
	var deep := DoctrineDef.new()
	deep.id = &"deep_baskets"
	deep.display_name = "Deep baskets"
	deep.cost = {"food": 80, "wood": 40}
	deep.research_time_s = 40.0
	deep.exclusive_group = &"settlement_doctrine"
	deep.modifier_key = &"carry_capacity_bonus"
	deep.modifier_value = 2
	defs[deep.id] = deep

	var drill := load("res://resources/doctrine.tres") as DoctrineDef
	if drill == null:
		drill = DoctrineDef.new()
		drill.id = &"drill_ground"
		drill.display_name = "Drill ground"
		drill.cost = {"food": 100, "wood": 30}
		drill.research_time_s = 45.0
		drill.exclusive_group = &"settlement_doctrine"
		drill.modifier_key = &"guard_hp_bonus"
		drill.modifier_value = 10
	defs[drill.id] = drill


func clear() -> void:
	player_state.clear()


func _ensure_player(owner_id: int) -> Dictionary:
	if not player_state.has(owner_id):
		player_state[owner_id] = {
			"pending": &"",
			"elapsed_s": 0.0,
			"completed": [] as Array[StringName],
			"locked_groups": {} as Dictionary,
			"applied_mods": {} as Dictionary,
		}
	return player_state[owner_id]


func start_research(owner_id: int, doctrine_id: StringName, eco: EconomySystem) -> Dictionary:
	if not defs.has(doctrine_id):
		return {"started": false, "reason": "unknown_doctrine"}
	var ps := _ensure_player(owner_id)
	var doc: DoctrineDef = defs[doctrine_id]

	if ps["pending"] != &"":
		return {"started": false, "reason": "research_already_pending"}
	if (ps["completed"] as Array).has(doctrine_id):
		return {"started": false, "reason": "already_completed"}
	if (ps["locked_groups"] as Dictionary).has(doc.exclusive_group):
		return {"started": false, "reason": "doctrine_excluded"}

	for res_key in doc.cost.keys():
		if eco.get_stock(owner_id, StringName(res_key)) < int(doc.cost[res_key]):
			return {"started": false, "reason": "insufficient_%s" % String(res_key)}

	for res_key in doc.cost.keys():
		var k := StringName(res_key)
		eco.stocks[owner_id][k] = eco.get_stock(owner_id, k) - int(doc.cost[res_key])

	ps["pending"] = doctrine_id
	ps["elapsed_s"] = 0.0
	return {"started": true, "reason": "ok", "doctrine_id": doctrine_id}


func cancel_pending(owner_id: int, eco: EconomySystem) -> Dictionary:
	var ps := _ensure_player(owner_id)
	var pending_id: StringName = ps["pending"]
	if pending_id == &"":
		return {"cancelled": false, "reason": "nothing_pending"}
	var doc: DoctrineDef = defs[pending_id]
	for res_key in doc.cost.keys():
		var k := StringName(res_key)
		eco.stocks[owner_id][k] = eco.get_stock(owner_id, k) + int(doc.cost[res_key])
	ps["pending"] = &""
	ps["elapsed_s"] = 0.0
	return {"cancelled": true, "reason": "ok", "cleared": pending_id}


func step(dt_s: float, combat: CombatSystem) -> Array[Dictionary]:
	var completed_events: Array[Dictionary] = []
	for owner_id in player_state.keys():
		var ps: Dictionary = player_state[owner_id]
		var pending_id: StringName = ps["pending"]
		if pending_id == &"":
			continue
		var doc: DoctrineDef = defs[pending_id]
		ps["elapsed_s"] = minf(doc.research_time_s, float(ps["elapsed_s"]) + dt_s)
		if float(ps["elapsed_s"]) + 1e-6 >= doc.research_time_s:
			ps["pending"] = &""
			ps["elapsed_s"] = 0.0
			(ps["completed"] as Array).append(pending_id)
			(ps["locked_groups"] as Dictionary)[doc.exclusive_group] = pending_id
			var applied := _apply_modifiers_once(int(owner_id), doc, combat)
			completed_events.append({
				"owner_id": int(owner_id),
				"doctrine_id": pending_id,
				"applied": applied,
			})
	return completed_events


func _apply_modifiers_once(owner_id: int, doc: DoctrineDef, combat: CombatSystem) -> bool:
	var ps := _ensure_player(owner_id)
	var applied_mods: Dictionary = ps["applied_mods"]
	if applied_mods.has(doc.id):
		return false # Idempotent guard: never apply bonus twice
	applied_mods[doc.id] = true

	if doc.modifier_key == &"guard_hp_bonus" and combat != null:
		for cid in combat.combatants.keys():
			var c: Dictionary = combat.combatants[cid]
			if int(c["owner_id"]) == owner_id and bool(c["alive"]) and c["type_id"] == &"guard":
				c["max_hp"] = int(c["max_hp"]) + doc.modifier_value
				c["hp"] = int(c["hp"]) + doc.modifier_value
	return true


func get_guard_hp_bonus(owner_id: int) -> int:
	var ps := _ensure_player(owner_id)
	if (ps["completed"] as Array).has(&"drill_ground"):
		return 10
	return 0


func get_carry_capacity_bonus(owner_id: int) -> int:
	var ps := _ensure_player(owner_id)
	if (ps["completed"] as Array).has(&"deep_baskets"):
		return 2
	return 0


func serialize() -> Dictionary:
	var out: Dictionary = {}
	for owner_id in player_state.keys():
		var ps: Dictionary = player_state[owner_id]
		var comp_arr: Array[String] = []
		for d in ps["completed"]:
			comp_arr.append(String(d))
		var locked_dict: Dictionary = {}
		for g in (ps["locked_groups"] as Dictionary).keys():
			locked_dict[String(g)] = String(ps["locked_groups"][g])
		var mods_dict: Dictionary = {}
		for m in (ps["applied_mods"] as Dictionary).keys():
			mods_dict[String(m)] = true
		out[str(owner_id)] = {
			"pending": String(ps["pending"]),
			"elapsed_s": float(ps["elapsed_s"]),
			"completed": comp_arr,
			"locked_groups": locked_dict,
			"applied_mods": mods_dict,
		}
	return out


func deserialize(data: Dictionary, combat: CombatSystem) -> void:
	player_state.clear()
	for k in data.keys():
		var oid := int(k)
		var entry: Dictionary = data[k]
		var comp: Array[StringName] = []
		for s in entry.get("completed", []):
			comp.append(StringName(s))
		var locked: Dictionary = {}
		var raw_locked: Dictionary = entry.get("locked_groups", {})
		for g in raw_locked.keys():
			locked[StringName(g)] = StringName(raw_locked[g])
		var mods: Dictionary = {}
		var raw_mods: Dictionary = entry.get("applied_mods", {})
		for m in raw_mods.keys():
			mods[StringName(m)] = true
		player_state[oid] = {
			"pending": StringName(entry.get("pending", "")),
			"elapsed_s": float(entry.get("elapsed_s", 0.0)),
			"completed": comp,
			"locked_groups": locked,
			"applied_mods": mods,
		}
		# Re-run idempotent modifier check; already-applied bonuses are NOT granted again
		for doc_id in comp:
			if defs.has(doc_id):
				_apply_modifiers_once(oid, defs[doc_id], combat)
