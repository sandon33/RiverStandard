extends Control

## Compact campaign HUD with contextual command and construction trays.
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
			_close_menu()
			_show_build(false)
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
	_setup_hud()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			if _match.paused:
				_on_pause_pressed()
			elif modal.visible:
				_close_menu()
			elif tray.visible:
				_show_build(false)
			elif _match_input != null and _match_input.pending_build_id != &"":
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
	for value in counters:
		counters[value].text = value.text
	$ObjectivesPanel.visible = _status_toast_timer > 0 or hints.button_pressed
	$ObjectivesPanel.visible = $ObjectivesPanel.visible and not objective_label.text.is_empty()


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
		modal.visible = _match.paused
		menu_rows.get_parent().hide()
		_match_input.set_process(not _match.paused)
		_match_input.set_process_unhandled_input(not _match.paused)
		tools_row.visible = not _match.paused and not tray.visible
		if _match.paused:
			_show_build(false)
			tools_row.hide()
			$CommandCard.hide()
		else:
			$CommandCard.visible = not _selected_ids.is_empty()


func _on_selection_changed(ids: Array[int]) -> void:
	_selected_ids = ids.duplicate()
	$CommandCard.visible = not ids.is_empty() and (tray == null or not tray.visible)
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

var counters := {}
var tray: VBoxContainer
var tools_row: HBoxContainer
var modal: ColorRect
var hints: CheckButton
var menu_rows: VBoxContainer
var settings_rows: VBoxContainer
var confirm_rows: VBoxContainer
var cards := {}
var filters := {}
var speed: Button
const INK := Color("#263534f5")
const BRASS := Color("#99997c")
const PICTURES := {
	"map":"M3 6L12 3L20 6L29 3V26L20 29L12 26L3 29Z M12 3V26 M20 6V29",
	"people":"M11 12a5 5 0 1 0 10 0a5 5 0 1 0 -10 0 M6 28Q16 10 26 28Z M4 10a3 3 0 1 0 6 0a3 3 0 1 0 -6 0 M22 10a3 3 0 1 0 6 0a3 3 0 1 0 -6 0 M2 23Q4 16 10 18 M30 23Q28 16 22 18",
	"build":"M4 27L22 9 M18 5L22 2L30 10L26 14Z M6 6L28 28 M2 11L11 2L15 6L6 15Z",
	"flag":"M7 29V4Q11 1 17 5T28 4V17Q23 20 17 17T7 17 M3 29H13",
	"book":"M4 4H13L16 7L19 4H28V26H19L16 29L13 26H4Z M16 7V28 M8 10H12 M20 10H24 M8 15H12 M20 15H24",
	"menu":"M4 8H28M4 16H28M4 24H28",
	"home":"M3 15L16 4L29 15 M7 12V28H13V19H19V28H25V12",
	"all":"M4 4H13V13H4ZM19 4H28V13H19ZM4 19H13V28H4ZM19 19H28V28H19Z",
	"shield":"M16 3L28 7V14Q28 24 16 30Q4 24 4 14V7Z M16 8V24M10 14H22",
	"close":"M6 6L26 26 M6 26L26 6",
	"plot":"M16 29V6M16 22Q5 22 5 12Q16 13 16 22M16 16Q27 15 27 5Q16 6 16 16",
	"depot":"M4 11L16 4L28 11V28H4Z M4 11H28 M9 28V16H23V28 M9 16L23 28 M23 16L9 28",
	"tower":"M5 3H10V8H14V3H18V8H22V3H27V12L23 15L26 29H6L9 15L5 12Z M9 15H23 M16 19V23",
	"stable":"M6 28L12 18L5 20L3 15L12 6L11 3L19 6Q28 10 27 28Z M13 11H14 M7 24H26",
	"workshop":"M3 8H29L24 15H19V23L25 26V28H7V26L13 23V16Q5 16 3 8Z"
}

const ICON_FILES := {
	"map": "res://assets/ui/icons/ui/map_icon.svg",
	"people": "res://assets/ui/icons/resources/population.png",
	"build": "res://assets/ui/icons/ui/build_icon.svg",
	"flag": "res://assets/ui/icons/ui/rally.png",
	"book": "res://assets/ui/icons/ui/scroll.png",
	"menu": "res://assets/ui/icons/ui/gear.png",
	"home": "res://assets/ui/icons/buildings/house.png",
	"all": "res://assets/ui/icons/ui/all_icon.svg",
	"shield": "res://assets/ui/icons/ui/armor.png",
	"close": "res://assets/ui/icons/ui/close_icon.svg",
	"plot": "res://assets/ui/icons/resources/food_wheat.png",
	"workshop": "res://assets/ui/icons/buildings/yard.png",
}

func _glyph(key: String) -> Texture2D:
	if ICON_FILES.has(key):
		var tex := load(String(ICON_FILES[key])) as Texture2D
		if tex != null:
			return tex
	var img := Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 32 32"><path fill="none" stroke="#f0c86e" stroke-linecap="round" stroke-linejoin="round" stroke-width="%s" d="%s"/></svg>' % ["3.8" if key=="build" else "2",PICTURES[key]])
	return ImageTexture.create_from_image(img)

func _skin(bg: Color = INK, rim: Color = BRASS) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = rim
	box.set_border_width_all(1)
	box.set_corner_radius_all(7)
	box.set_content_margin_all(5)
	box.shadow_size = 3
	box.shadow_color = Color(0,0,0,.45)
	return box

func _place(c: Control, anchor: Vector2, offset: Vector2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH if anchor.x==.5 else Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if anchor.y==1 else Control.GROW_DIRECTION_END
	c.offset_left = offset.x
	c.offset_right = offset.x
	c.offset_top = offset.y
	c.offset_bottom = offset.y

func _button(parent: Control, key: String, title: String, action: Callable, dimensions: Vector2, caption := "") -> Button:
	var b := Button.new()
	parent.add_child(b)
	b.name = title.replace(" ","")
	b.custom_minimum_size = dimensions
	b.tooltip_text = title
	b.text = caption
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",17)
	if key != "":
		b.icon = _glyph(key)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if caption=="" else HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width",int(dimensions.y*.72))
	b.add_theme_stylebox_override("normal",_skin())
	b.add_theme_stylebox_override("hover",_skin(Color("#50635b")))
	b.add_theme_stylebox_override("pressed",_skin(Color("#aba16b")))
	b.pressed.connect(action)
	return b

func _row(parent: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation",2)
	return h

func _stats(parent: Control, values: Array, pictures: Array) -> void:
	var frame := PanelContainer.new()
	parent.add_child(frame)
	frame.size_flags_horizontal = SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel",_skin())
	var line := _row(frame)
	for i in values.size():
		if i: line.add_child(VSeparator.new())
		var item := _row(line)
		item.custom_minimum_size.x = 70
		item.tooltip_text = values[i].name.trim_suffix("Val").trim_suffix("Label")
		item.mouse_filter = MOUSE_FILTER_STOP
		if pictures[i] != "":
			var pic := TextureRect.new()
			item.add_child(pic)
			pic.texture = load("res://assets/ui/icons/"+pictures[i]+".png")
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2(26,24)
			pic.mouse_filter = MOUSE_FILTER_IGNORE
		var val := Label.new()
		item.add_child(val)
		val.add_theme_font_size_override("font_size",16)
		counters[values[i]] = val


func _setup_hud() -> void:
	for old in [$StocksPanel,$TopRightBar,$MinimapZoom,$CommandCard]:
		old.hide()
	$MinimapPanel.custom_minimum_size = Vector2(280,280)
	$MinimapPanel.mouse_filter = MOUSE_FILTER_IGNORE
	_place($MinimapPanel,Vector2(0,1),Vector2(20,-18))
	_place($CommandCard,Vector2(.5,1),Vector2(0,-110))
	for panel in [$ObjectivesPanel,$CommandCard,pause_overlay,$AdvancementPanel]:
		panel.add_theme_stylebox_override("panel",_skin())
	_place($ObjectivesPanel,Vector2.ZERO,Vector2(20,24))
	var top := VBoxContainer.new()
	add_child(top)
	top.name = "Resources"
	_place(top,Vector2(.5,0),Vector2(0,22))
	_stats(top,[wood_val,stone_val,food_val,gold_val,iron_val],["resources/wood_logs","resources/stone","resources/food_apple","resources/gold","resources/iron"])
	_stats(top,[worker_val,pop_val,timer_label],["units/worker","resources/population",""])
	_stats(top,[age_label],[""])
	var menu := _button(self,"menu","Menu",_open_menu,Vector2(106,44),"Menu")
	_place(menu,Vector2(1,0),Vector2(-130,22))
	speed = _button(self,"","Game speed",_cycle_speed,Vector2(78,36),"1x  +")
	_place(speed,Vector2(0,1),Vector2(248,-28))
	tools_row = _row(self)
	tools_row.name = "Toolbar"
	_place(tools_row,Vector2(.5,1),Vector2(0,-28))
	_button(tools_row,"map","Toggle map",func(): $MinimapPanel.visible = not $MinimapPanel.visible,Vector2(62,48))
	_button(tools_row,"people","Commands",func(): $CommandCard.visible = not $CommandCard.visible,Vector2(62,48))
	_button(tools_row,"build","Build",_show_build.bind(true),Vector2(78,76))
	_button(tools_row,"flag","Rally",func(): $CommandCard/Margin/HBox/CommandsPanel/Grid/RallyBtn.pressed.emit(),Vector2(62,48))
	_button(tools_row,"book","Advancement",_toggle_advancement,Vector2(62,48))
	for btn in tools_row.get_children():
		btn.size_flags_vertical = SIZE_SHRINK_END
	_make_tray()
	_make_menu()
	move_child(pause_overlay,-1)
	move_child(result_banner,-1)

func _cycle_speed() -> void:
	Engine.time_scale = 2.0 if Engine.time_scale == 1 else (.5 if Engine.time_scale == 2 else 1.0)
	speed.text = str(Engine.time_scale)+"x  +"

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _make_tray() -> void:
	tray = VBoxContainer.new()
	add_child(tray)
	tray.name = "Construction"
	tray.add_theme_constant_override("separation",10)
	_place(tray,Vector2(.5,1),Vector2(0,-28))
	var line := _row(tray)
	line.name = "Cards"
	for key in ["house","depot","plot","yard","tower","stable","workshop"]:
		var title := String(key).capitalize()
		var card := _button(line,"",title,_choose.bind(StringName(key)),Vector2(112,156))
		cards[key] = card
		var layout := VBoxContainer.new()
		card.add_child(layout)
		layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,6)
		layout.mouse_filter = MOUSE_FILTER_IGNORE
		var art := TextureRect.new()
		layout.add_child(art)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.size_flags_vertical = SIZE_EXPAND_FILL
		art.texture = load("res://assets/ui/icons/buildings/card_%s.res" % key)
		art.mouse_filter = MOUSE_FILTER_IGNORE
		var cost := _row(layout)
		cost.mouse_filter = MOUSE_FILTER_IGNORE
		card.set_meta("cost_row",cost)
		var divider := HSeparator.new()
		divider.mouse_filter = MOUSE_FILTER_IGNORE
		layout.add_child(divider)
		var label := Label.new()
		layout.add_child(label)
		label.text = title
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tabs := _row(tray)
	tabs.name = "Categories"
	for tab in ["all","home","plot","shield","workshop"]:
		var names := {"all":"All buildings","home":"Housing and storage","plot":"Economy","shield":"Military","workshop":"Industry"}
		var b := _button(tabs,tab,names[tab],_filter.bind(tab),Vector2(66,52))
		b.toggle_mode = true
		filters[tab] = b
	_button(tabs,"close","Close",_show_build.bind(false),Vector2(66,52))
	tray.hide()

func _filter(tab: String) -> void:
	var groups := {"home":["house","depot"],"plot":["plot","depot"],"shield":["yard","tower","stable"],"workshop":["workshop"]}
	for key in filters: filters[key].set_pressed_no_signal(tab==key)
	for key in cards: cards[key].visible = tab=="all" or key in groups[tab]
	tray.reset_size()

func _show_build(on: bool) -> void:
	tray.visible = on
	tools_row.visible = not on
	$CommandCard.visible = not on and not _selected_ids.is_empty()
	if on:
		advancement_panel.hide()
		for key in cards:
			var def := _match.definitions.get_building(StringName(key))
			var row: HBoxContainer = cards[key].get_meta("cost_row")
			if row.get_child_count() == 0:
				for resource in def.cost:
					var pic := TextureRect.new()
					row.add_child(pic)
					pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					pic.custom_minimum_size = Vector2(20,22)
					pic.mouse_filter = MOUSE_FILTER_IGNORE
					pic.texture = load("res://assets/ui/icons/resources/%s.png" % ("wood_logs" if resource == "wood" else resource))
					var amount := Label.new()
					row.add_child(amount)
					amount.add_theme_font_size_override("font_size",14)
					amount.text = str(def.cost[resource])
			cards[key].tooltip_text = "%s • %d seconds" % [key.capitalize(),def.build_time_s]
		_filter("all")

func _choose(id: StringName) -> void:
	_show_build(false)
	$CommandCard.hide()
	_enter_build(id)

func _make_menu() -> void:
	modal = ColorRect.new()
	add_child(modal)
	modal.name = "GameMenu"
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.color = Color(0,0,0,.34)
	modal.gui_input.connect(func(e):
		if not _match.paused and e is InputEventMouseButton and e.pressed: _close_menu()
	)
	var panel := PanelContainer.new()
	modal.add_child(panel)
	panel.add_theme_stylebox_override("panel",_skin())
	_place(panel,Vector2(1,0),Vector2(-274,72))
	for page in ["Options","Settings","Confirm"]:
		var rows := VBoxContainer.new()
		panel.add_child(rows)
		rows.name = page
		rows.custom_minimum_size.x = 240
		match page:
			"Options": menu_rows = rows
			"Settings": settings_rows = rows
			"Confirm": confirm_rows = rows
	var dims := Vector2(220,46)
	_button(menu_rows,"","Pause",_pause_menu,dims,"Pause")
	_button(menu_rows,"","Settings",_page.bind(settings_rows),dims,"Settings")
	_button(menu_rows,"","Quit",_page.bind(confirm_rows),dims,"Quit")
	mute_music_btn.reparent(settings_rows)
	hints = CheckButton.new()
	settings_rows.add_child(hints)
	hints.text = "Tutorial hints"
	hints.button_pressed = false
	var fullscreen := CheckButton.new()
	settings_rows.add_child(fullscreen)
	fullscreen.text = "Fullscreen"
	fullscreen.button_pressed = get_window().mode == Window.MODE_FULLSCREEN
	fullscreen.toggled.connect(func(enabled): get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED)
	_button(settings_rows,"","Back",_page.bind(menu_rows),dims,"Back")
	var warning := Label.new()
	confirm_rows.add_child(warning)
	warning.text = "Quit and lose unsaved progress?"
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(confirm_rows,"","Quit game",func(): get_tree().quit(),dims,"Quit game")
	_button(confirm_rows,"","Cancel",_page.bind(menu_rows),dims,"Cancel")
	modal.hide()

func _page(rows: VBoxContainer) -> void:
	for page in [menu_rows,settings_rows,confirm_rows]:
		page.visible = page==rows
	rows.get_parent().reset_size()

func _open_menu() -> void:
	if _match.paused or result_banner.visible: return
	menu_rows.get_parent().show()
	_page(menu_rows)
	modal.show()
	_match_input.set_process(false)
	_match_input.set_process_unhandled_input(false)

func _close_menu() -> void:
	modal.hide()
	_match_input.set_process(true)
	_match_input.set_process_unhandled_input(true)

func _pause_menu() -> void:
	_close_menu()
	_on_pause_pressed()
