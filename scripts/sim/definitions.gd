class_name Definitions
extends RefCounted

## Read-only registry of unit and building definitions from docs/balancing.md.
## Prevents duplicate IDs, negative costs, and runtime mutation of shared data.

var _units: Dictionary = {}
var _buildings: Dictionary = {}
var _locked: bool = false


func load_defaults(cell_m: float = 2.0) -> void:
	_units = {}
	_buildings = {}
	_locked = false

	_register_unit(_make_unit(&"worker", 40, 0, 3, 2.0, 1.0, 2.2, 14.0, 20.0, 1, {"food": 50}, {}))
	_register_unit(_make_unit(&"guard", 90, 2, 9, 1.5, 1.8, 3.0, 16.0, 24.0, 1, {"food": 60, "wood": 20}, {"rider": 8}))
	_register_unit(_make_unit(&"bow", 50, 0, 7, 2.0, 12.0, 3.2, 20.0, 28.0, 1, {"food": 40, "wood": 40}, {"guard": 3}))
	_register_unit(_make_unit(&"rider", 115, 2, 12, 1.5, 1.5, 5.0, 20.0, 35.0, 1, {"food": 90, "gold": 30}, {"bow": 5}))
	_register_unit(_make_unit(&"ram", 220, 5, 8, 3.0, 2.0, 1.6, 12.0, 50.0, 3, {"wood": 140, "gold": 60}, {"structure": 42}))

	_register_building(_make_building(&"hall", Vector2i(4, 4), 1200, 3, 0.0, {}, 10, [&"worker"], &"", true))
	_register_building(_make_building(&"house", Vector2i(2, 2), 250, 1, 20.0, {"wood": 40}, 5, [], &"hall", false))
	_register_building(_make_building(&"depot", Vector2i(2, 2), 350, 1, 25.0, {"wood": 60}, 0, [], &"hall", true))
	_register_building(_make_building(&"yard", Vector2i(3, 3), 600, 2, 40.0, {"wood": 100}, 0, [&"guard", &"bow"], &"hall", false))
	_register_building(_make_building(&"plot", Vector2i(2, 2), 120, 0, 20.0, {"wood": 50}, 0, [], &"depot", false))
	_register_building(_make_building(&"tower", Vector2i(2, 2), 550, 3, 40.0, {"wood": 60, "stone": 80}, 0, [], &"yard", false))
	_register_building(_make_building(&"stable", Vector2i(3, 3), 650, 2, 45.0, {"wood": 130}, 0, [&"rider"], &"charter", false))
	_register_building(_make_building(&"workshop", Vector2i(3, 3), 700, 2, 45.0, {"wood": 120, "stone": 40}, 0, [&"ram"], &"charter", false))

	# Authored footprint units span two metres.
	for building in _buildings.values():
		building.footprint = Vector2i(Vector2(building.footprint) * ((1.5 if cell_m == 0.5 else 2.0) / cell_m))
	_units.make_read_only()
	_buildings.make_read_only()
	_locked = true


func is_locked() -> bool:
	return _locked


func get_unit(id: StringName) -> UnitDef:
	return _units.get(id, null)


func get_building(id: StringName) -> BuildingDef:
	return _buildings.get(id, null)


func get_unit_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _units.keys():
		out.append(k)
	return out


func get_building_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _buildings.keys():
		out.append(k)
	return out


func validate() -> Array[String]:
	var errors: Array[String] = []
	var seen_units: Dictionary = {}
	for k in _units.keys():
		var u: UnitDef = _units[k]
		if u == null or u.id == &"":
			errors.append("Unit entry has empty id for key '%s'" % String(k))
			continue
		if seen_units.has(u.id):
			errors.append("Duplicate unit id '%s'" % String(u.id))
		seen_units[u.id] = true
		if u.hp <= 0:
			errors.append("Unit '%s' has non-positive hp: %d" % [String(u.id), u.hp])
		if u.speed_mps < 0.0:
			errors.append("Unit '%s' has negative speed: %f" % [String(u.id), u.speed_mps])
		if u.pop_cost < 0:
			errors.append("Unit '%s' has negative pop_cost: %d" % [String(u.id), u.pop_cost])
		for res_key in u.cost.keys():
			if int(u.cost[res_key]) < 0:
				errors.append("Unit '%s' has negative cost for '%s'" % [String(u.id), String(res_key)])

	var seen_buildings: Dictionary = {}
	for k in _buildings.keys():
		var b: BuildingDef = _buildings[k]
		if b == null or b.id == &"":
			errors.append("Building entry has empty id for key '%s'" % String(k))
			continue
		if seen_buildings.has(b.id):
			errors.append("Duplicate building id '%s'" % String(b.id))
		seen_buildings[b.id] = true
		if b.hp <= 0:
			errors.append("Building '%s' has non-positive hp: %d" % [String(b.id), b.hp])
		if b.footprint.x <= 0 or b.footprint.y <= 0:
			errors.append("Building '%s' has invalid footprint: %s" % [String(b.id), str(b.footprint)])
		for res_key in b.cost.keys():
			if int(b.cost[res_key]) < 0:
				errors.append("Building '%s' has negative cost for '%s'" % [String(b.id), String(res_key)])
		for prod_id in b.produces:
			if not _units.has(prod_id):
				errors.append("Building '%s' produces unknown unit '%s'" % [String(b.id), String(prod_id)])

	return errors


func _register_unit(def: UnitDef) -> void:
	assert(not _locked, "Definitions registry is locked")
	assert(not _units.has(def.id), "Duplicate unit id: %s" % String(def.id))
	_units[def.id] = def.duplicate_immutable()


func _register_building(def: BuildingDef) -> void:
	assert(not _locked, "Definitions registry is locked")
	assert(not _buildings.has(def.id), "Duplicate building id: %s" % String(def.id))
	_buildings[def.id] = def.duplicate_immutable()


static func _make_unit(
	id: StringName,
	hp: int,
	armor: int,
	damage: int,
	attack_interval_s: float,
	reach_m: float,
	speed_mps: float,
	sight_m: float,
	train_time_s: float,
	pop_cost: int,
	cost: Dictionary,
	bonuses: Dictionary
) -> UnitDef:
	var u := UnitDef.new()
	u.id = id
	u.hp = hp
	u.armor = armor
	u.damage = damage
	u.attack_interval_s = attack_interval_s
	u.reach_m = reach_m
	u.speed_mps = speed_mps
	u.sight_m = sight_m
	u.train_time_s = train_time_s
	u.pop_cost = pop_cost
	u.cost = cost
	u.bonuses = bonuses
	return u


static func _make_building(
	id: StringName,
	footprint: Vector2i,
	hp: int,
	armor: int,
	build_time_s: float,
	cost: Dictionary,
	pop_provided: int,
	produces: Array[StringName],
	unlock_by: StringName,
	is_deposit: bool
) -> BuildingDef:
	var b := BuildingDef.new()
	b.id = id
	b.footprint = footprint
	b.hp = hp
	b.armor = armor
	b.build_time_s = build_time_s
	b.cost = cost
	b.pop_provided = pop_provided
	b.produces = produces
	b.unlock_by = unlock_by
	b.is_deposit = is_deposit
	return b
