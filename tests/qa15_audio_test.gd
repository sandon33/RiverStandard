extends SceneTree

## QA-15: Feedback, audio pools, buses & adaptive music (P15-T001 & P15-T002)
## Pass condition: World voices stay within 32 and disabling music leaves warning audible.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var packed: PackedScene = load("res://scenes/Audio.tscn")
	_assert_true(packed != null, "scenes/Audio.tscn must load")
	var mgr: AudioManager = packed.instantiate() as AudioManager
	root.add_child(mgr)
	await process_frame

	# 1. Verify all 6 buses route into Master
	for b in [&"Music", &"Ambience", &"SFX", &"Combat", &"Dialogue", &"UI"]:
		var idx := AudioServer.get_bus_index(b)
		_assert_true(idx >= 0, "Audio bus must exist: %s" % String(b))
		_assert_true(AudioServer.get_bus_send(idx) == &"Master", "Bus %s must route to Master" % String(b))

	# 2. Flood world voices beyond 32 -> pool must cap strictly at <= 32
	for i in range(60):
		var cue: StringName = [&"AXE", &"PICK", &"BUILD", &"SHOT", &"HIT", &"FALL"][i % 6]
		mgr.play_cue(cue, float(i % 35), true)
	_assert_true(mgr.active_world_voices.size() <= 32, "World voices must stay <= 32, got %d" % mgr.active_world_voices.size())

	# 3. Distance culling (> 40 m) & fog-of-war gating
	var culled := mgr.play_cue(&"HIT", 45.0, true)
	_assert_true(not bool(culled["played"]) and culled["reason"] == "culled_distance", "World cue > 40 m must be culled")
	var hidden := mgr.play_cue(&"HIT", 10.0, false)
	_assert_true(not bool(hidden["played"]) and hidden["reason"] == "not_visible", "Hidden hostile cue must not play")

	# 4. Disabling Music leaves WARN audible on UI bus
	mgr.set_bus_muted(&"Music", true)
	_assert_true(mgr.is_bus_muted(&"Music"), "Music bus must be muted")
	var warn_res := mgr.play_cue(&"WARN", 0.0, true)
	_assert_true(bool(warn_res["played"]) and warn_res["bus"] == &"UI", "WARN must remain audible with Music muted")

	# 5. Adaptive music escalates on 3 hits in 5s and 10 engaged units, cools after 20s quiet
	var l1 := mgr.step_adaptive_music(0.5, 3, 2)
	_assert_true(l1 == AudioManager.MusicLayer.SKIRMISH, "3 hits in 5s must enter SKIRMISH")
	var l2 := mgr.step_adaptive_music(0.5, 0, 12)
	_assert_true(l2 == AudioManager.MusicLayer.BATTLE, "10+ engaged units must enter BATTLE")
	var l3 := mgr.step_adaptive_music(21.0, 0, 0)
	_assert_true(l3 == AudioManager.MusicLayer.PEACE, "20s quiet must return to PEACE")

	# 6. Particle cap <= 1500
	var spawned := mgr.spawn_particles(2000)
	_assert_true(spawned == 1500 and mgr.active_particles == 1500, "Particles must cap at 1500, got %d" % mgr.active_particles)

	mgr.queue_free()
	if _failed:
		printerr("QA-15 FAILED")
		quit(1)
		return

	print("PASS: QA-15 feedback (6 buses -> Master, world voices=%d<=32, Music muted leaves WARN audible, adaptive layers, particles capped 1500)" % mgr.active_world_voices.size())
	quit(0)
