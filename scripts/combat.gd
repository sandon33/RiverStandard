class_name CombatSystem
extends RefCounted

## Deterministic combat resolution: damage formula, cooldown persistence,
## 18 m/s aimed projectiles (0.6 m hit radius, dodgeable, no friendly fire),
## simultaneous hit resolution before deaths, and hall defeat/draw evaluation.

const ARROW_SPEED_MPS: float = 18.0
const ARROW_HIT_RADIUS_M: float = 0.6

var combatants: Dictionary = {} # entity_id -> state dict
var projectiles: Array[Dictionary] = []
var next_shot_id: int = 1
var match_result: StringName = &"" # &"", &"win_1", &"win_2", &"draw"


func clear() -> void:
	combatants.clear()
	projectiles.clear()
	next_shot_id = 1
	match_result = &""


static func compute_damage(base_damage: int, bonus: int, target_armor: int) -> int:
	return maxi(1, base_damage + bonus - target_armor)


func register_unit(
	entity_id: int,
	owner_id: int,
	def: UnitDef,
	position: Vector3,
	is_ranged: bool = false
) -> void:
	combatants[entity_id] = {
		"id": entity_id,
		"owner_id": owner_id,
		"type_id": def.id,
		"is_structure": false,
		"is_hall": false,
		"is_ranged": is_ranged or (def.id == &"bow"),
		"position": position,
		"hp": def.hp,
		"max_hp": def.hp,
		"armor": def.armor,
		"damage": def.damage,
		"bonuses": def.bonuses.duplicate(),
		"attack_interval_s": def.attack_interval_s,
		"reach_m": def.reach_m,
		"cooldown_s": 0.0,
		"target_id": -1,
		"alive": true,
	}


func register_structure(
	entity_id: int,
	owner_id: int,
	def: BuildingDef,
	position: Vector3,
	is_hall: bool = false
) -> void:
	combatants[entity_id] = {
		"id": entity_id,
		"owner_id": owner_id,
		"type_id": def.id,
		"is_structure": true,
		"is_hall": is_hall or (def.id == &"hall"),
		"is_ranged": false,
		"position": position,
		"hp": def.hp,
		"max_hp": def.hp,
		"armor": def.armor,
		"damage": 0,
		"bonuses": {},
		"attack_interval_s": 2.0,
		"reach_m": 0.0,
		"cooldown_s": 0.0,
		"target_id": -1,
		"alive": true,
	}


func set_target(attacker_id: int, target_id: int) -> void:
	if combatants.has(attacker_id):
		# Cooldown intentionally persists across target switches
		combatants[attacker_id]["target_id"] = target_id


func step(dt_s: float) -> Dictionary:
	var shots_fired: Array[Dictionary] = []
	var pending_damage: Dictionary = {} # target_id -> int total damage
	var dead_this_tick: Array[int] = []

	# 1. Tick cooldowns and generate attacks (melee direct, ranged projectile)
	var ids := combatants.keys()
	ids.sort()
	for aid in ids:
		var a: Dictionary = combatants[aid]
		if not bool(a["alive"]):
			continue
		a["cooldown_s"] = maxf(0.0, float(a["cooldown_s"]) - dt_s)
		if int(a["damage"]) <= 0:
			continue
		var tid := int(a["target_id"])
		if tid < 0 or not combatants.has(tid):
			continue
		var t: Dictionary = combatants[tid]
		if not bool(t["alive"]) or int(t["owner_id"]) == int(a["owner_id"]):
			continue
		var dist := (a["position"] as Vector3).distance_to(t["position"] as Vector3)
		if dist > float(a["reach_m"]) + 1e-4:
			continue
		if float(a["cooldown_s"]) > 1e-6:
			continue

		a["cooldown_s"] = float(a["attack_interval_s"])
		var bonus := _get_bonus(a, t)
		var dmg := compute_damage(int(a["damage"]), bonus, int(t["armor"]))

		if bool(a["is_ranged"]):
			var shot_id := next_shot_id
			next_shot_id += 1
			var shot := {
				"shot_id": shot_id,
				"owner_id": int(a["owner_id"]),
				"origin": a["position"],
				"position": a["position"],
				"aim_point": t["position"],
				"speed_mps": ARROW_SPEED_MPS,
				"base_damage": int(a["damage"]),
				"bonuses": (a["bonuses"] as Dictionary).duplicate(),
			}
			projectiles.append(shot)
			shots_fired.append(shot.duplicate())
		else:
			pending_damage[tid] = int(pending_damage.get(tid, 0)) + dmg

	# 2. Advance projectiles toward fixed aim_point; hit nearest enemy within 0.6 m
	var surviving_proj: Array[Dictionary] = []
	for p in projectiles:
		var cur_pos: Vector3 = p["position"]
		var aim: Vector3 = p["aim_point"]
		var to_aim := aim - cur_pos
		var dist := to_aim.length()
		var max_move := float(p["speed_mps"]) * dt_s
		if dist <= max_move + 1e-5:
			var hit_id := _find_nearest_enemy_at(int(p["owner_id"]), aim, ARROW_HIT_RADIUS_M)
			if hit_id >= 0:
				var ht: Dictionary = combatants[hit_id]
				var bonus := _get_bonus(p, ht)
				var dmg := compute_damage(int(p["base_damage"]), bonus, int(ht["armor"]))
				pending_damage[hit_id] = int(pending_damage.get(hit_id, 0)) + dmg
		else:
			p["position"] = cur_pos + to_aim.normalized() * max_move
			surviving_proj.append(p)
	projectiles = surviving_proj

	# 3. Apply all simultaneous damage BEFORE clearing any deaths
	for tid in pending_damage.keys():
		if not combatants.has(tid):
			continue
		var t: Dictionary = combatants[tid]
		if not bool(t["alive"]):
			continue
		t["hp"] = maxi(0, int(t["hp"]) - int(pending_damage[tid]))

	for cid in combatants.keys():
		var c: Dictionary = combatants[cid]
		if bool(c["alive"]) and int(c["hp"]) <= 0:
			c["alive"] = false
			dead_this_tick.append(int(cid))

	# 4. Evaluate hall defeat / draw
	match_result = _evaluate_result()
	return {
		"shots_fired": shots_fired,
		"dead": dead_this_tick,
		"result": match_result,
	}


func _evaluate_result() -> StringName:
	var has_hall_1 := false
	var has_hall_2 := false
	var saw_hall_1 := false
	var saw_hall_2 := false
	for cid in combatants.keys():
		var c: Dictionary = combatants[cid]
		if not bool(c["is_hall"]):
			continue
		if int(c["owner_id"]) == 1:
			saw_hall_1 = true
			if bool(c["alive"]):
				has_hall_1 = true
		elif int(c["owner_id"]) == 2:
			saw_hall_2 = true
			if bool(c["alive"]):
				has_hall_2 = true
	if not (saw_hall_1 and saw_hall_2):
		return &""
	if not has_hall_1 and not has_hall_2:
		return &"draw"
	if not has_hall_2:
		return &"win_1"
	if not has_hall_1:
		return &"win_2"
	return &""


func _find_nearest_enemy_at(attacker_owner: int, point: Vector3, radius: float) -> int:
	var best_id := -1
	var best_dist := radius
	var ids := combatants.keys()
	ids.sort()
	for cid in ids:
		var c: Dictionary = combatants[cid]
		if not bool(c["alive"]) or int(c["owner_id"]) == attacker_owner:
			continue
		var d := (c["position"] as Vector3).distance_to(point)
		if d <= best_dist + 1e-6:
			best_dist = d
			best_id = int(cid)
	return best_id


static func _get_bonus(attacker: Dictionary, target: Dictionary) -> int:
	var bonuses: Dictionary = attacker.get("bonuses", {})
	if bool(target["is_structure"]) and bonuses.has("structure"):
		return int(bonuses["structure"])
	var t_key := String(target["type_id"])
	if bonuses.has(t_key):
		return int(bonuses[t_key])
	return 0
