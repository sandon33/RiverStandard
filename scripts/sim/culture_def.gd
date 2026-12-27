class_name CultureDef
extends Resource

## Immutable culture roster definition (docs/civilizations.md).

@export var id: StringName = &""
@export var display_name: String = ""
@export var starting_workers: int = 10
@export var starting_stock: Dictionary = {"food": 200, "wood": 180, "stone": 50, "gold": 0}
@export var allowed_units: Array[StringName] = []
@export var allowed_buildings: Array[StringName] = []
@export var allowed_doctrines: Array[StringName] = []
@export var banner_shape: StringName = &"heron"
@export var primary_color: Color = Color(0.71, 0.42, 0.28, 1.0)
@export var trim_color: Color = Color(0.77, 0.67, 0.44, 1.0)
