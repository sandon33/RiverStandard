extends Control

## Minimal HUD showing selection count and drag-box overlay.
## Blocks mouse input so clicks on the panel never reach world selection.

@onready var selection_label: Label = $SelectionPanel/Margin/HBox/SelectionLabel
@onready var center_button: Button = $SelectionPanel/Margin/HBox/CenterButton
@onready var selection_box: ColorRect = $SelectionBox

var _match_input: MatchInput


func _ready() -> void:
	_match_input = get_node_or_null("../../MatchInput") as MatchInput
	if _match_input != null:
		_match_input.selection_changed.connect(_on_selection_changed)
		_match_input.drag_rect_changed.connect(_on_drag_rect_changed)
		_on_selection_changed(_match_input.selected_ids)
	if center_button != null:
		center_button.pressed.connect(_on_center_pressed)
	if selection_box != null:
		selection_box.visible = false


func _on_selection_changed(ids: Array[int]) -> void:
	if selection_label != null:
		selection_label.text = "Selected: %d" % ids.size()


func _on_drag_rect_changed(rect: Rect2, active: bool) -> void:
	if selection_box == null:
		return
	selection_box.visible = active
	if active:
		selection_box.position = rect.position
		selection_box.size = rect.size


func _on_center_pressed() -> void:
	if _match_input != null:
		_match_input.center_on_selection()
