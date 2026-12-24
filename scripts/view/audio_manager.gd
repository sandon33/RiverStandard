class_name AudioManager
extends Node

## Audio bus routing, 32-voice world pool with priority stealing, adaptive music
## state, and particle budget guard (docs/audio_vfx.md).

const BUSES: Array[StringName] = [&"Music", &"Ambience", &"SFX", &"Combat", &"Dialogue", &"UI"]
const MAX_WORLD_VOICES: int = 32
const CULL_DISTANCE_M: float = 40.0
const MAX_PARTICLES: int = 1500
const WARN_COOLDOWN_S: float = 10.0

const CUE_CONFIG: Dictionary = {
	&"SEL": {"bus": &"Dialogue", "limit": 1, "priority": 2, "world": false},
	&"GO": {"bus": &"Dialogue", "limit": 1, "priority": 2, "world": false},
	&"AXE": {"bus": &"SFX", "limit": 4, "priority": 1, "world": true},
	&"PICK": {"bus": &"SFX", "limit": 4, "priority": 1, "world": true},
	&"BUILD": {"bus": &"SFX", "limit": 4, "priority": 1, "world": true},
	&"SHOT": {"bus": &"Combat", "limit": 6, "priority": 2, "world": true},
	&"HIT": {"bus": &"Combat", "limit": 8, "priority": 2, "world": true},
	&"FALL": {"bus": &"Combat", "limit": 2, "priority": 3, "world": true},
	&"BANK": {"bus": &"Ambience", "limit": 1, "priority": 0, "world": true},
	&"WARN": {"bus": &"UI", "limit": 1, "priority": 10, "world": false},
	&"DONE": {"bus": &"UI", "limit": 1, "priority": 5, "world": false},
}

enum MusicLayer {
	PEACE = 0,
	SKIRMISH = 1,
	BATTLE = 2,
}

var bus_muted: Dictionary = {}
var active_world_voices: Array[Dictionary] = []
var active_ui_events: Array[Dictionary] = []
var music_layer: MusicLayer = MusicLayer.PEACE
var active_particles: int = 0

var _sim_time_s: float = 0.0
var _last_warn_s: float = -999.0
var _recent_hits_s: Array[float] = []
var _quiet_timer_s: float = 0.0


func _ready() -> void:
	ensure_buses()


func ensure_buses() -> void:
	for bus_name in BUSES:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx < 0:
			AudioServer.add_bus()
			idx = AudioServer.get_bus_count() - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")
		if not bus_muted.has(bus_name):
			bus_muted[bus_name] = false


func set_bus_muted(bus_name: StringName, muted: bool) -> void:
	bus_muted[bus_name] = muted
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_mute(idx, muted)


func is_bus_muted(bus_name: StringName) -> bool:
	return bool(bus_muted.get(bus_name, false))


func play_cue(
	cue_id: StringName,
	distance_m: float = 0.0,
	is_visible: bool = true
) -> Dictionary:
	if not CUE_CONFIG.has(cue_id):
		return {"played": false, "reason": "unknown_cue"}
	var cfg: Dictionary = CUE_CONFIG[cue_id]
	var bus: StringName = cfg["bus"]
	if is_bus_muted(bus):
		return {"played": false, "reason": "bus_muted"}
	if not is_visible and bool(cfg["world"]):
		return {"played": false, "reason": "not_visible"}
	if bool(cfg["world"]) and distance_m > CULL_DISTANCE_M:
		return {"played": false, "reason": "culled_distance"}

	if cue_id == &"WARN":
		if _sim_time_s - _last_warn_s < WARN_COOLDOWN_S:
			return {"played": false, "reason": "cooldown"}
		_last_warn_s = _sim_time_s
		var ev := {"cue": cue_id, "bus": bus, "time_s": _sim_time_s, "audible": true}
		active_ui_events.append(ev)
		return {"played": true, "bus": bus, "reason": "ok"}

	if not bool(cfg["world"]):
		var ev := {"cue": cue_id, "bus": bus, "time_s": _sim_time_s, "audible": true}
		active_ui_events.append(ev)
		return {"played": true, "bus": bus, "reason": "ok"}

	# Enforce per-cue polyphony limit
	var limit := int(cfg["limit"])
	var same_cue_count := 0
	for v in active_world_voices:
		if v["cue"] == cue_id:
			same_cue_count += 1
	if same_cue_count >= limit:
		# Steal furthest voice of same cue if new one is closer
		var victim_idx := _find_furthest_voice_idx(cue_id)
		if victim_idx >= 0 and float(active_world_voices[victim_idx]["distance_m"]) > distance_m:
			active_world_voices.remove_at(victim_idx)
		else:
			return {"played": false, "reason": "cue_limit"}

	# Enforce strict 32-voice world pool cap (steal lowest priority / furthest)
	if active_world_voices.size() >= MAX_WORLD_VOICES:
		var steal_idx := _find_steal_candidate_idx(int(cfg["priority"]), distance_m)
		if steal_idx < 0:
			return {"played": false, "reason": "pool_full"}
		active_world_voices.remove_at(steal_idx)

	active_world_voices.append({
		"cue": cue_id,
		"bus": bus,
		"priority": int(cfg["priority"]),
		"distance_m": distance_m,
		"time_s": _sim_time_s,
	})
	return {"played": true, "bus": bus, "reason": "ok"}


func spawn_particles(count: int) -> int:
	if count <= 0:
		return 0
	var allowed := mini(count, MAX_PARTICLES - active_particles)
	active_particles += allowed
	return allowed


func step_adaptive_music(dt_s: float, new_hostile_hits: int, engaged_units: int) -> MusicLayer:
	_sim_time_s += dt_s
	for _i in range(new_hostile_hits):
		_recent_hits_s.append(_sim_time_s)
	var pruned: Array[float] = []
	for t in _recent_hits_s:
		if _sim_time_s - t <= 5.0:
			pruned.append(t)
	_recent_hits_s = pruned

	if engaged_units >= 10:
		music_layer = MusicLayer.BATTLE
		_quiet_timer_s = 0.0
	elif _recent_hits_s.size() >= 3:
		if music_layer < MusicLayer.SKIRMISH:
			music_layer = MusicLayer.SKIRMISH
		_quiet_timer_s = 0.0
	else:
		_quiet_timer_s += dt_s
		if _quiet_timer_s >= 20.0:
			music_layer = MusicLayer.PEACE

	return music_layer


func _find_furthest_voice_idx(cue_id: StringName) -> int:
	var best_idx := -1
	var best_dist := -1.0
	for i in range(active_world_voices.size()):
		var v: Dictionary = active_world_voices[i]
		if v["cue"] == cue_id and float(v["distance_m"]) > best_dist:
			best_dist = float(v["distance_m"])
			best_idx = i
	return best_idx


func _find_steal_candidate_idx(new_prio: int, new_dist: float) -> int:
	var best_idx := -1
	var worst_prio := new_prio
	var worst_dist := new_dist
	for i in range(active_world_voices.size()):
		var v: Dictionary = active_world_voices[i]
		var vp := int(v["priority"])
		var vd := float(v["distance_m"])
		if vp < worst_prio or (vp == worst_prio and vd > worst_dist):
			worst_prio = vp
			worst_dist = vd
			best_idx = i
	return best_idx
