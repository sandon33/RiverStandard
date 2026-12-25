extends Control

## Integrated RTS HUD (walnut/ivory/brass, unclipped at 1280x720).
## Shows live resource stocks, pop, age/time, tutorial objectives, minimap,
## selection count, command buttons (Worker/House/Depot/Yard/Save/Load/Pause/Restart),
## and Victory/Defeat/Draw overlay.

@onready var stocks_label: Label = $StocksPanel/StocksLabel
@onready var age_label: Label = $AgePanel/AgeLabel
@onready var objective_label: Label = $ObjectivesPanel/ObjectiveLabel
@onready var selection_label: Label = $SelectionPanel/Margin/HBox/SelectionLabel
@onready var center_button: Button = $SelectionPanel/Margin/HBox/CenterButton
@onready var selection_box: ColorRect = $SelectionBox
@onready var result_banner: PanelContainer = $ResultBanner
@onready var result_label: Label = $ResultBanner/VBox/ResultLabel
@onready var pause_overlay: PanelContainer = $PauseOverlay
@onready var mute_music_btn: CheckButton = $PauseOverlay/VBox/MuteMusicBtn

var _match: MatchController
var _match_input: MatchInput
var _audio: AudioManager


func _ready() -> void:
	_match = get_node_or_null("../..") as MatchController
	_match_input = get_node_or_null("../../MatchInput") as MatchInput
	_audio = get_node_or_null("../../Audio") as AudioManager

	if _match_input != null:
		_match_input.selection_changed.connect(_on_selection_changed)
		_match_input.drag_rect_changed.connect(_on_drag_rect_changed)
		_on_selection_changed(_match_input.selected_ids)
	if _match != null:
		_match.match_ended.connect(_on_match_ended)
		_match.match_restarted.connect(func(_s):
			if result_banner: result_banner.visible = false
			if pause_overlay: pause_overlay.visible = false
		)

	if center_button != null:
		center_button.pressed.connect(func(): if _match_input: _match_input.center_on_selection())

	_bind_btn("CommandsPanel/Grid/WorkerBtn", func(): if _match: _match.issue_train(1, &"worker"))
	_bind_btn("CommandsPanel/Grid/GuardBtn", func(): if _match: _match.issue_train(1, &"guard"))
	_bind_btn("CommandsPanel/Grid/HouseBtn", func(): _enter_build(&"house"))
	_bind_btn("CommandsPanel/Grid/YardBtn", func(): _enter_build(&"yard"))
	_bind_btn("CommandsPanel/Grid/SaveBtn", _on_save_pressed)
	_bind_btn("CommandsPanel/Grid/LoadBtn", _on_load_pressed)
	_bind_btn("CommandsPanel/Grid/PauseBtn", _on_pause_pressed)
	_bind_btn("CommandsPanel/Grid/RestartBtn", func(): if _match: _match.restart())
	_bind_btn("ResultBanner/VBox/RematchBtn", func(): if _match: _match.restart())
	_bind_btn("PauseOverlay/VBox/ResumeBtn", _on_pause_pressed)
	_bind_btn("PauseOverlay/VBox/PauseRestartBtn", func(): if _match: _match.restart())

	if mute_music_btn != null:
		mute_music_btn.toggled.connect(func(on: bool):
			if _audio != null:
				_audio.set_bus_muted(&"Music", on)
		)

	if selection_box != null:
		selection_box.visible = false
	if result_banner != null:
		result_banner.visible = false
	if pause_overlay != null:
		pause_overlay.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			_on_pause_pressed()
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _match == null:
		return
	var f := _match.economy.get_stock(1, &"food")
	var w := _match.economy.get_stock(1, &"wood")
	var s := _match.economy.get_stock(1, &"stone")
	var g := _match.economy.get_stock(1, &"gold")
	var pop_u := _match.production.get_pop_used(1)
	var pop_c := _match.production.get_pop_cap(1)
	if stocks_label != null:
		stocks_label.text = "Food %d   Wood %d   Stone %d   Gold %d   Pop %d/%d" % [f, w, s, g, pop_u, pop_c]

	if age_label != null:
		var total_s := int(_match.state.sim_time_s)
		var mm := int(total_s / 60)
		var ss := total_s % 60
		age_label.text = "Settlement · %02d:%02d%s" % [mm, ss, " [PAUSED]" if _match.paused else ""]

	if objective_label != null:
		objective_label.text = _match.tutorial.get_prompt()


func _enter_build(building_id: StringName) -> void:
	if _match == null or not _match.hall_ids.has(1):
		return
	# Place near first legal free cell adjacent to player 1's hall
	var bdef := _match.definitions.get_building(building_id)
	var h_center: Vector2i = _match.state.entities[_match.hall_ids[1]]["cell"]
	var site := GovernorAI._find_build_site(_match.grid, h_center + Vector2i(4, -2), bdef.footprint)
	if site.x >= 0:
		_match.issue_build(1, building_id, site)


func _on_save_pressed() -> void:
	if _match == null:
		return
	var snap := SnapshotStore.capture_snapshot(_match.state, _match.economy, _match.production, _match.research)
	SaveSystem.save_atomic("quick_save", snap)


func _on_load_pressed() -> void:
	if _match == null:
		return
	var res := SaveSystem.load_safe("quick_save", {}, true)
	if bool(res["loaded"]):
		SnapshotStore.apply_snapshot(res["data"], _match.state, _match.economy, _match.production, _match.research, _match.combat)


func _on_pause_pressed() -> void:
	if _match == null:
		return
	if _match.state.phase == MatchState.Phase.RESULT:
		return
	_match.paused = not _match.paused
	if pause_overlay != null:
		pause_overlay.visible = _match.paused


func _on_selection_changed(ids: Array[int]) -> void:
	if selection_label != null:
		selection_label.text = "No selection" if ids.is_empty() else "Selected: %d" % ids.size()
		if ids.size() == 1 and _match != null:
			var entity: Dictionary = _match.state.entities.get(ids[0], {})
			selection_label.text = String(entity.get("def_id", "Unit")).capitalize()
	if not ids.is_empty() and _match != null:
		for id in ids:
			var rec: Dictionary = _match.state.entities.get(id, {})
			if rec.get("def_id") != &"worker" or rec.get("owner_id") != 1:
				continue
			var worker: Dictionary = _match.economy.workers.get(id, {})
			var stationary := bool(_match.movement.get_unit_state(id).get("arrived", true))
			if stationary and worker.get("state") == EconomySystem.WorkerState.IDLE:
				_match.tutorial.record_event(&"idle_worker_selected")
				break


func _on_drag_rect_changed(rect: Rect2, active: bool) -> void:
	if selection_box == null:
		return
	selection_box.visible = active
	if active:
		selection_box.position = rect.position
		selection_box.size = rect.size


func _on_match_ended(result: StringName) -> void:
	if result_banner == null or result_label == null:
		return
	result_banner.visible = true
	if result == &"win_1":
		result_label.text = "VICTORY"
	elif result == &"win_2":
		result_label.text = "DEFEAT"
	else:
		result_label.text = "DRAW"


func _bind_btn(path: String, cb: Callable) -> void:
	var btn := get_node_or_null(path) as Button
	if btn != null:
		btn.pressed.connect(cb)
