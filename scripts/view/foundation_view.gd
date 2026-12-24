class_name FoundationView
extends Node3D

## Switches visual stages (stakes / frame / finished) at 0%, 33%, and 100%.

@onready var stakes_node: Node3D = $Stakes
@onready var frame_node: Node3D = $Frame
@onready var finished_node: Node3D = $Finished

var current_stage: int = 0


func _ready() -> void:
	set_stage(current_stage)


func set_stage(stage: int) -> void:
	current_stage = stage
	if stakes_node != null:
		stakes_node.visible = (stage == ConstructionSystem.Stage.STAKES)
	if frame_node != null:
		frame_node.visible = (stage == ConstructionSystem.Stage.FRAME)
	if finished_node != null:
		finished_node.visible = (stage == ConstructionSystem.Stage.FINISHED)
