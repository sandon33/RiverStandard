class_name DoctrineDef
extends Resource

## Immutable doctrine/technology definition matching docs/civilizations.md.

@export var id: StringName = &""
@export var display_name: String = ""
@export var cost: Dictionary = {}
@export var research_time_s: float = 40.0
@export var exclusive_group: StringName = &"settlement_doctrine"
@export var modifier_key: StringName = &""
@export var modifier_value: int = 0
