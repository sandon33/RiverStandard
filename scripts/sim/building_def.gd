class_name BuildingDef
extends Resource

## Immutable building blueprint matching docs/balancing.md.
## Never mutate instances during a match.

@export var id: StringName = &""
@export var footprint: Vector2i = Vector2i(2, 2)
@export var hp: int = 350
@export var armor: int = 1
@export var build_time_s: float = 25.0
@export var cost: Dictionary = {"wood": 60}
@export var pop_provided: int = 0
@export var produces: Array[StringName] = []
@export var unlock_by: StringName = &""
@export var is_deposit: bool = false
@export var view: PackedScene


func duplicate_immutable() -> BuildingDef:
	var copy := BuildingDef.new()
	copy.id = id
	copy.footprint = footprint
	copy.hp = hp
	copy.armor = armor
	copy.build_time_s = build_time_s
	copy.cost = cost.duplicate(true)
	copy.cost.make_read_only()
	copy.pop_provided = pop_provided
	copy.produces = produces.duplicate()
	copy.produces.make_read_only()
	copy.unlock_by = unlock_by
	copy.is_deposit = is_deposit
	copy.view = view
	return copy
