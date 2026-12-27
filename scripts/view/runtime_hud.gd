extends Control

## Redesigned medieval walnut-and-gold RTS HUD using extracted AoE-style icons.
## Preserves all node paths asserted by tests/e2e_playable_test.gd.

@onready var stocks_label: Label = $StocksPanel/StocksLabel
@onready var food_val: Label = $StocksPanel/Margin/HBox/FoodVal
@onready var wood_val: Label = $StocksPanel/Margin/HBox/WoodVal
@onready var stone_val: Label = $StocksPanel/Margin/HBox/StoneVal
@onready var iron_val: Label = $StocksPanel/Margin/HBox/IronVal
@onready var gold_val: Label = $StocksPanel/Margin/HBox/GoldVal
@onready var pop_val: Label = $StocksPanel/Margin/HBox/PopVal
@onready var worker_val: Label = $StocksPanel/Margin/HBox/WorkerVal
@onready var age_label: Label = $StocksPanel/Margin/HBox/AgeLabel
@onready var timer_label: Label = $StocksPanel/Margin/HBox/TimerLabel

@onready var objective_label: Label = $ObjectivesPanel/Margin/HBox/ObjectiveLabel
@onready var advancement_panel: PanelContainer = $AdvancementPanel

@onready var portrait_rect: TextureRect = $CommandCard/Margin/HBox/SelectionSide/InfoRow/PortraitFrame/Portrait
@onready var selection_label: Label = $CommandCard/Margin/HBox/SelectionSide/HeaderRow/SelectionLabel
@onready var hp_bar: ProgressBar = $CommandCard/Margin/HBox/SelectionSide/InfoRow/StatsVBox/HPBar
@onready var hp_text: Label = $CommandCard/Margin/HBox/SelectionSide/InfoRow/StatsVBox/HPBar/HPText
@onready var armor_label: Label = $CommandCard/Margin/HBox/SelectionSide/InfoRow/StatsVBox/ArmorRow/ArmorLabel
@onready var center_button: Button = $CommandCard/Margin/HBox/SelectionSide/HeaderRow/CenterButton

@onready var selection_box: ColorRect = $SelectionBox
@onready var result_banner: PanelContainer = $ResultBanner
@onready var result_label: Label = $ResultBanner/VBox/ResultLabel
@onready var pause_overlay: PanelContainer = $PauseOverlay
@onready var mute_music_btn: CheckButton = $PauseOverlay/VBox/MuteMusicBtn

var _match: MatchController
var _match_input: MatchInput
var _cam_rig: CameraRig
var _audio: AudioManager
var _selected_ids: Array[int] = []
var _portraits: Dictionary = {}
var _status_toast: String = ""
var _status_toast_timer: float = 0.0


func _ready() -> void:
	_match = get_node_or_null("../..") as MatchController
	_match_input = get_node_or_null("../../MatchInput") as MatchInput
	_cam_rig = get_node_or_null("../../CameraRig") as CameraRig
	_audio = get_node_or_null("../../Audio") as AudioManager

	_portraits = {
		&"hall": load("res://assets/ui/icons/buildings/hall.png"),
		&"house": load("res://assets/ui/icons/buildings/house.png"),
		&"yard": load("res://assets/ui/icons/buildings/yard.png"),
		&"worker": load("res://assets/ui/icons/units/worker.png"),
		&"guard": load("res://assets/ui/icons/units/guard.png"),
	}

	if _match_input != null:
		_match_input.selection_changed.connect(_on_selection_changed)
		_match_input.drag_rect_changed.connect(_on_drag_rect_changed)
		_match_input.status_message.connect(_show_status)
		_on_selection_changed(_match_input.selected_ids)
	if _match != null:
		_match.match_ended.connect(_on_match_ended)
		_match.hud_message.connect(_show_status)
		_match.match_restarted.connect(func(_s):
			if result_banner: result_banner.visible = false
			if pause_overlay: pause_overlay.visible = false
		)

	if center_button != null:
		center_button.pressed.connect(func():
			if _match_input != null and not _match_input.selected_ids.is_empty():
				_match_input.center_on_selection()
				_show_status("Centered on selection.")
			elif _match != null and _match.hall_ids.has(1) and _cam_rig != null:
				var hpos: Vector3 = _match.state.entities[_match.hall_ids[1]]["position"]
				_cam_rig.focus_point(hpos)
				_show_status("Centered on Town Hall.")
		)

	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/WorkerBtn", func():
		if _match == null: return
		var res := _match.issue_train(1, &"worker")
		_show_status("Training Worker..." if bool(res.get("accepted", false)) else "Cannot train Worker (%s)" % String(res.get("reason", "unavailable")))
	)
	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/GuardBtn", func():
		if _match == null: return
		var res := _match.issue_train(1, &"guard")
		_show_status("Training Guard..." if bool(res.get("accepted", false)) else "Need Yard / resources to train Guard")
	)
	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/HouseBtn", func(): _enter_build(&"house"))
	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/YardBtn", func(): _enter_build(&"yard"))
	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/RallyBtn", func():
		if _match_input != null:
			_match_input.begin_rally_mode()
			_show_status("Left-click ground to set gather point (Right-click/Esc cancels).")
	)
	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/SaveBtn", _on_save_pressed)
	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/LoadBtn", _on_load_pressed)
	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/PauseBtn", _on_pause_pressed)
	_bind_btn("CommandCard/Margin/HBox/CommandsPanel/Grid/RestartBtn", func():
		if _match:
			_match.restart()
			_show_status("Match restarted.")
	)

	# Top-right utility buttons
	_bind_btn("TopRightBar/Margin/HBox/BannerBtn", _toggle_advancement)
	_bind_btn("TopRightBar/Margin/HBox/ScrollBtn", _toggle_advancement)
	_bind_btn("TopRightBar/Margin/HBox/TopPauseBtn", _on_pause_pressed)
	_bind_btn("TopRightBar/Margin/HBox/GearBtn", _on_pause_pressed)

	# Minimap zoom buttons
	_bind_btn("MinimapZoom/ZoomInBtn", func(): _zoom_camera(-4.0))
	_bind_btn("MinimapZoom/ZoomOutBtn", func(): _zoom_camera(4.0))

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
	if advancement_panel != null:
		advancement_panel.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			if _match_input != null and _match_input.pending_build_id != &"":
				_match_input.cancel_placement()
				_show_status("Placement cancelled.")
			elif _match_input != null and _match_input.pending_rally_mode:
				_match_input.cancel_rally_mode()
				_show_status("Gather point cancelled.")
			else:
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

	var p1_workers := 0
	for eid in _match.state.entities.keys():
		var rec: Dictionary = _match.state.entities[eid]
		if int(rec.get("owner_id", -1)) == 1 and rec.get("def_id") == &"worker":
			p1_workers += 1

	if stocks_label != null:
		stocks_label.text = "Food %d   Wood %d   Stone %d   Gold %d   Pop %d/%d" % [f, w, s, g, pop_u, pop_c]
	if food_val != null: food_val.text = str(f)
	if wood_val != null: wood_val.text = str(w)
	if stone_val != null: stone_val.text = str(s)
	if gold_val != null: gold_val.text = str(g)
	iron_val.text = str(_match.economy.get_stock(1, &"iron"))
	if pop_val != null: pop_val.text = "%d/%d" % [pop_u, pop_c]
	if worker_val != null: worker_val.text = str(p1_workers)

	var total_s := int(_match.state.sim_time_s)
	var mm := int(total_s / 60)
	var ss := total_s % 60
	if age_label != null:
		age_label.text = "I · Settlement%s" % (" [PAUSED]" if _match.paused else "")
	if timer_label != null:
		timer_label.text = "%02d:%02d" % [mm, ss]

	if _status_toast_timer > 0.0:
		_status_toast_timer -= _delta
	if objective_label != null:
		objective_label.text = _status_toast if _status_toast_timer > 0.0 else _match.tutorial.get_prompt()

	_refresh_selection_stats()


func _refresh_selection_stats() -> void:
	if _match == null:
		return
	var target_id := -1
	if _selected_ids.size() >= 1 and _match.state.entities.has(_selected_ids[0]):
		target_id = _selected_ids[0]
	elif _match.hall_ids.has(1):
		target_id = int(_match.hall_ids[1])

	if target_id < 0 or not _match.state.entities.has(target_id):
		if selection_label != null: selection_label.text = "No selection"
		if hp_bar != null: hp_bar.value = 0.0
		if hp_text != null: hp_text.text = "—"
		if armor_label != null: armor_label.text = "Armor 0"
		return

	var entity: Dictionary = _match.state.entities[target_id]
	var def_id: StringName = entity.get("def_id", &"hall")
	if selection_label != null:
		if _selected_ids.size() > 1:
			selection_label.text = "Selected: %d" % _selected_ids.size()
		elif def_id == &"hall":
			selection_label.text = "Town Hall"
		else:
			selection_label.text = String(def_id).capitalize()

	if portrait_rect != null and _portraits.has(def_id):
		portrait_rect.texture = _portraits[def_id]

	var hp := 100
	var max_hp := 100
	var armor := 0
	if _match.combat != null and _match.combat.combatants.has(target_id):
		var c: Dictionary = _match.combat.combatants[target_id]
		hp = int(c.get("hp", 100))
		max_hp = maxi(1, int(c.get("max_hp", 100)))
		armor = int(c.get("armor", 0))
	elif def_id == &"hall":
		hp = 1500
		max_hp = 1500
		armor = 5

	if hp_bar != null:
		hp_bar.max_value = float(max_hp)
		hp_bar.value = float(clampi(hp, 0, max_hp))
	if hp_text != null:
		hp_text.text = "%d / %d" % [hp, max_hp]
	if armor_label != null:
		armor_label.text = "Armor %d" % armor


func _toggle_advancement() -> void:
	if advancement_panel != null:
		advancement_panel.visible = not advancement_panel.visible


func _zoom_camera(delta_y: float) -> void:
	if _cam_rig == null:
		return
	var cam := _cam_rig.get_node_or_null("Camera3D") as Camera3D
	if cam != null:
		var p := cam.position
		p.y = clampf(p.y + delta_y, 16.0, 52.0)
		p.z = p.y * 0.84
		cam.position = p


func _show_status(msg: String, duration_s: float = 3.2) -> void:
	_status_toast = msg
	_status_toast_timer = duration_s
	if objective_label != null:
		objective_label.text = msg


func _enter_build(building_id: StringName) -> void:
	if _match == null or not _match.hall_ids.has(1):
		return
	if _match_input != null:
		_match_input.enter_placement(building_id)
	else:
		var bdef := _match.definitions.get_building(building_id)
		var h_center: Vector2i = _match.state.entities[_match.hall_ids[1]]["cell"]
		var site := GovernorAI._find_build_site(_match.grid, h_center + Vector2i(4, -2), bdef.footprint)
		if site.x >= 0:
			_match.issue_build(1, building_id, site)


func _on_save_pressed() -> void:
	if _match == null:
		return
	var snap := SnapshotStore.capture_snapshot(_match.state, _match.economy, _match.production, _match.research)
	var res := SaveSystem.save_atomic("quick_save_oyster_reach", snap)
	_show_status("Game saved." if bool(res.get("saved", false)) else "Save failed.")


func _on_load_pressed() -> void:
	if _match == null:
		return
	var res := SaveSystem.load_safe("quick_save_oyster_reach", {}, true)
	if bool(res["loaded"]):
		SnapshotStore.apply_snapshot(res["data"], _match.state, _match.economy, _match.production, _match.research, _match.combat)
		_show_status("Save loaded.")
	else:
		_show_status("No saved game found.")


func _on_pause_pressed() -> void:
	if _match == null:
		return
	if _match.state.phase == MatchState.Phase.RESULT:
		return
	_match.paused = not _match.paused
	if pause_overlay != null:
		pause_overlay.visible = _match.paused


func _on_selection_changed(ids: Array[int]) -> void:
	_selected_ids = ids.duplicate()
	_refresh_selection_stats()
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
