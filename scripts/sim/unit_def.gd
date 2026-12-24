class_name UnitDef
extends Resource

## Immutable unit blueprint matching docs/balancing.md.
## Never mutate instances during a match.

@export var id: StringName = &""
@export var hp: int = 40
@export var armor: int = 0
@export var damage: int = 3
@export var attack_interval_s: float = 2.0
@export var reach_m: float = 1.0
@export var speed_mps: float = 3.0
@export var sight_m: float = 8.0
@export var train_time_s: float = 20.0
@export var pop_cost: int = 1
@export var cost: Dictionary = {"food": 50}
@export var bonuses: Dictionary = {}
@export var view: PackedScene


func duplicate_immutable() -> UnitDef:
	var copy := UnitDef.new()
	copy.id = id
	copy.hp = hp
	copy.armor = armor
	copy.damage = damage
	copy.attack_interval_s = attack_interval_s
	copy.reach_m = reach_m
	copy.speed_mps = speed_mps
	copy.sight_m = sight_m
	copy.train_time_s = train_time_s
	copy.pop_cost = pop_cost
	copy.cost = cost.duplicate(true)
	copy.cost.make_read_only()
	copy.bonuses = bonuses.duplicate(true)
	copy.bonuses.make_read_only()
	copy.view = view
	return copy
