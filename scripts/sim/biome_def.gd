class_name BiomeDef
extends Resource

## Terrain biome variant definition (docs/maps.md).

@export var id: StringName = &""
@export var display_name: String = ""
@export var ground_color: Color = Color(0.76, 0.64, 0.45, 1.0)
@export var obstacle_color: Color = Color(0.55, 0.42, 0.30, 1.0)
@export var pass_count: int = 2
@export var decorative_prop: StringName = &"thorn_scrub"
