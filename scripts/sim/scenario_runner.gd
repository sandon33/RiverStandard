class_name ScenarioRunner
extends RefCounted

## Manages scripted scenario progression, Daran courier fallback marker,
## survival timer, and single-fire mission win advancement (docs/civilizations.md).

var missions: Dictionary = {} # id -> MissionDef
var active_mission_id: StringName = &""
var survival_elapsed_s: float = 0.0
var courier_alive: bool = true
var courier_delivered: bool = false
var fallback_marker_active: bool = false
var fallback_marker_cell: Vector2i = Vector2i(-1, -1)
var win_fired: bool = false
var win_advance_count: int = 0
var unlocked_missions: Array[StringName] = []


func _init() -> void:
	load_defaults()


func load_defaults() -> void:
	missions = {}
	var m1 := load("res://resources/missions.tres") as MissionDef
	if m1 == null:
		m1 = MissionDef.new()
		m1.id = &"surveyor_tutorial"
		m1.title = "The Knotted Cord"
		m1.cast_name = "Mira"
		m1.next_mission_id = &"courier_defence"
	missions[m1.id] = m1

	var m2 := MissionDef.new()
	m2.id = &"courier_defence"
	m2.title = "The Exposed Ford"
	m2.cast_name = "Daran"
	m2.objective_text = "Hold the north ford until the horn sounds."
	m2.survival_duration_s = 60.0
	m2.next_mission_id = &""
	m2.fallback_marker_cell = Vector2i(47, 26)
	missions[m2.id] = m2


func start_mission(mission_id: StringName) -> bool:
	if not missions.has(mission_id):
		return false
	active_mission_id = mission_id
	survival_elapsed_s = 0.0
	courier_alive = true
	courier_delivered = false
	fallback_marker_active = false
	fallback_marker_cell = Vector2i(-1, -1)
	win_fired = false
	win_advance_count = 0
	return true


func on_courier_lost() -> void:
	if not courier_alive or courier_delivered:
		return
	courier_alive = false
	var m: MissionDef = missions.get(active_mission_id, null)
	fallback_marker_active = true
	fallback_marker_cell = m.fallback_marker_cell if m != null else Vector2i(47, 26)


func on_courier_delivered() -> void:
	if not courier_alive:
		return
	courier_delivered = true
	fallback_marker_active = false


func step(dt_s: float) -> Dictionary:
	if active_mission_id == &"" or not missions.has(active_mission_id):
		return {"won": false}
	var m: MissionDef = missions[active_mission_id]
	if m.survival_duration_s > 0.0:
		survival_elapsed_s += dt_s
		if survival_elapsed_s + 1e-6 >= m.survival_duration_s:
			return complete_mission()
	return {"won": false, "elapsed_s": survival_elapsed_s}


func complete_mission() -> Dictionary:
	if win_fired:
		return {"won": false, "already_completed": true, "advance_count": win_advance_count}
	win_fired = true
	win_advance_count += 1
	var m: MissionDef = missions.get(active_mission_id, null)
	var next_id: StringName = m.next_mission_id if m != null else &""
	if next_id != &"" and not unlocked_missions.has(next_id):
		unlocked_missions.append(next_id)
	return {"won": true, "already_completed": false, "next_mission_id": next_id, "advance_count": win_advance_count}
