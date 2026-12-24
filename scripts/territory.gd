class_name TerritorySystem
extends RefCounted

## Charter age unlock, Ridge Compact modifier, River Standard crossing control,
## contested capture/decay, non-stacking 1.2x loaded speed bonus, and atomic tribute
## (docs/gameplay.md & civilizations.md).

const STANDARD_COST_WOOD: int = 60
const STANDARD_RAISE_TIME_S: float = 20.0
const STANDARD_AURA_RADIUS_M: float = 12.0
const STANDARD_SPEED_MULT: float = 1.2
const CAPTURE_TIME_S: float = 15.0
const DECAY_RATE_PER_S: float = 1.0

var sites: Dictionary = {} # site_id -> {id, position, owner_id, capture_progress_s, capturer_owner_id}
var charter_unlocked: Dictionary = {} # owner_id -> bool


func clear() -> void:
	sites.clear()
	charter_unlocked.clear()


func register_site(site_id: int, position: Vector3, owner_id: int = 0) -> void:
	sites[site_id] = {
		"id": site_id,
		"position": position,
		"owner_id": owner_id,
		"capture_progress_s": 0.0,
		"capturer_owner_id": 0,
	}


func can_advance_charter(
	owner_id: int,
	has_doctrine: bool,
	finished_yards: int,
	finished_houses: int,
	eco: EconomySystem
) -> Dictionary:
	if bool(charter_unlocked.get(owner_id, false)):
		return {"valid": false, "reason": "already_unlocked"}
	if not has_doctrine:
		return {"valid": false, "reason": "requires_doctrine"}
	if finished_yards < 1:
		return {"valid": false, "reason": "requires_yard"}
	if finished_houses < 2:
		return {"valid": false, "reason": "requires_two_houses"}
	if eco.get_stock(owner_id, &"food") < 350:
		return {"valid": false, "reason": "insufficient_food"}
	if eco.get_stock(owner_id, &"gold") < 150:
		return {"valid": false, "reason": "insufficient_gold"}
	return {"valid": true, "reason": "ok"}


func unlock_charter(owner_id: int, eco: EconomySystem) -> bool:
	eco.stocks[owner_id][&"food"] = eco.get_stock(owner_id, &"food") - 350
	eco.stocks[owner_id][&"gold"] = eco.get_stock(owner_id, &"gold") - 150
	charter_unlocked[owner_id] = true
	return true


func raise_standard(site_id: int, owner_id: int, eco: EconomySystem) -> Dictionary:
	if not sites.has(site_id):
		return {"raised": false, "reason": "unknown_site"}
	if eco.get_stock(owner_id, &"wood") < STANDARD_COST_WOOD:
		return {"raised": false, "reason": "insufficient_wood"}
	eco.stocks[owner_id][&"wood"] = eco.get_stock(owner_id, &"wood") - STANDARD_COST_WOOD
	var s: Dictionary = sites[site_id]
	s["owner_id"] = owner_id
	s["capture_progress_s"] = 0.0
	s["capturer_owner_id"] = 0
	return {"raised": true, "reason": "ok"}


## Returns worker movement speed with non-stacking 1.2x cap for loaded friendly workers near a standard.
func get_effective_worker_speed(
	base_speed_mps: float,
	owner_id: int,
	world_pos: Vector3,
	is_carrying_cargo: bool
) -> float:
	if not is_carrying_cargo:
		return base_speed_mps
	var boosted := false
	for sid in sites.keys():
		var s: Dictionary = sites[sid]
		if int(s["owner_id"]) != owner_id:
			continue
		if world_pos.distance_to(s["position"]) <= STANDARD_AURA_RADIUS_M:
			boosted = true
			break
	if boosted:
		return minf(base_speed_mps * STANDARD_SPEED_MULT, base_speed_mps * STANDARD_SPEED_MULT)
	return base_speed_mps


func step_capture(
	site_id: int,
	dt_s: float,
	capturing_owner_id: int,
	has_hostile_worker: bool,
	has_defending_soldier: bool
) -> Dictionary:
	if not sites.has(site_id):
		return {"flipped": false}
	var s: Dictionary = sites[site_id]

	# Defending soldier pauses capture immediately
	if has_defending_soldier:
		return {"flipped": false, "paused": true, "owner_id": int(s["owner_id"]), "progress_s": float(s["capture_progress_s"])}

	if has_hostile_worker and capturing_owner_id != int(s["owner_id"]):
		if int(s["capturer_owner_id"]) != capturing_owner_id:
			s["capturer_owner_id"] = capturing_owner_id
			s["capture_progress_s"] = 0.0
		s["capture_progress_s"] = minf(CAPTURE_TIME_S, float(s["capture_progress_s"]) + dt_s)
		if float(s["capture_progress_s"]) + 1e-6 >= CAPTURE_TIME_S:
			s["owner_id"] = capturing_owner_id
			s["capture_progress_s"] = 0.0
			s["capturer_owner_id"] = 0
			return {"flipped": true, "paused": false, "owner_id": int(s["owner_id"]), "progress_s": 0.0}
		return {"flipped": false, "paused": false, "owner_id": int(s["owner_id"]), "progress_s": float(s["capture_progress_s"])}

	# Empty site decays by 1.0 s per second
	if float(s["capture_progress_s"]) > 0.0:
		s["capture_progress_s"] = maxf(0.0, float(s["capture_progress_s"]) - DECAY_RATE_PER_S * dt_s)
		if float(s["capture_progress_s"]) <= 1e-6:
			s["capture_progress_s"] = 0.0
			s["capturer_owner_id"] = 0
	return {"flipped": false, "paused": false, "owner_id": int(s["owner_id"]), "progress_s": float(s["capture_progress_s"])}


static func get_rider_gold_cost(culture_id: StringName, base_gold_cost: int) -> int:
	if culture_id == &"ridge_compact":
		return maxi(0, base_gold_cost - 10)
	return base_gold_cost


static func transfer_tribute(
	from_owner_id: int,
	to_owner_id: int,
	kind: StringName,
	amount: int,
	eco: EconomySystem
) -> Dictionary:
	if amount <= 0:
		return {"transferred": false, "reason": "invalid_amount"}
	if from_owner_id == to_owner_id:
		return {"transferred": false, "reason": "same_player"}
	if eco.get_stock(from_owner_id, kind) < amount:
		return {"transferred": false, "reason": "insufficient_funds"}
	eco.stocks[from_owner_id][kind] = eco.get_stock(from_owner_id, kind) - amount
	eco.stocks[to_owner_id][kind] = eco.get_stock(to_owner_id, kind) + amount
	return {"transferred": true, "reason": "ok", "amount": amount}
