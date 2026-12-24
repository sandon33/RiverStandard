class_name MissionDef
extends Resource

## Scenario mission metadata (docs/civilizations.md).

@export var id: StringName = &""
@export var title: String = ""
@export var cast_name: String = ""
@export var objective_text: String = ""
@export var survival_duration_s: float = 0.0
@export var next_mission_id: StringName = &""
@export var fallback_marker_cell: Vector2i = Vector2i(47, 26)
