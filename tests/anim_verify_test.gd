extends SceneTree

## Verifies Idle, Walk, Run (Jog_Fwd), and Jump animations ACTUALLY animate bone rotations
## on ALL 6 playable game characters (5 villagers/workers + knight guard).

var _failed: bool = false


func _check(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true
	else:
		print("OK: ", msg)


func _test_char(model_path: String, lib: AnimationLibrary, clips: Array[String]) -> void:
	var n := (load(model_path) as PackedScene).instantiate() as Node3D
	var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap: AnimationPlayer = null
	var aps := n.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		ap = aps[0] as AnimationPlayer
	else:
		ap = AnimationPlayer.new()
		n.add_child(ap)
		ap.add_animation_library("", lib)

	var bone_name := "UpperLeg.L" if sk.find_bone("UpperLeg.L") >= 0 else "UpperArm.L"
	var bi := sk.find_bone(bone_name)
	for clip in clips:
		var found := ""
		for an in ap.get_animation_list():
			if String(an) == clip or String(an).to_lower().find(clip.to_lower()) >= 0:
				found = String(an)
				break
		if found == "":
			_check(false, "%s missing clip %s" % [model_path.get_file(), clip])
			continue
		ap.play(found)
		ap.seek(0.0, true)
		var q0 := sk.get_bone_pose_rotation(bi)
		ap.seek(0.32, true)
		var q1 := sk.get_bone_pose_rotation(bi)
		var deg := rad_to_deg(q0.angle_to(q1))
		var min_deg := 0.15 if clip == "Idle" else 0.3
		_check(deg > min_deg, "%s :: %s (%s) moved %s by %.2f deg" % [model_path.get_file(), clip, found, bone_name, deg])
	n.free()


func _init() -> void:
	var male_lib := load("res://assets/animations/universal/rts_villager_male_anims.tres") as AnimationLibrary
	var female_lib := load("res://assets/animations/universal/rts_villager_female_anims.tres") as AnimationLibrary

	var v_clips: Array[String] = ["Idle", "Walk", "Jog_Fwd", "Sprint", "Jump", "Interact", "Hit_Chest", "Death01"]
	_test_char("res://assets/models/units/quaternius_cc0/farmer_male.glb", male_lib, v_clips)
	_test_char("res://assets/models/units/quaternius_cc0/villager_male_adventurer.glb", male_lib, v_clips)
	_test_char("res://assets/models/units/quaternius_cc0/worker_male.glb", male_lib, v_clips)
	_test_char("res://assets/models/units/quaternius_cc0/villager_female_medieval.glb", female_lib, v_clips)
	_test_char("res://assets/models/units/quaternius_cc0/worker_female.glb", female_lib, v_clips)

	var g_clips: Array[String] = ["Idle", "Walking", "Run", "Jump", "Run_swordAttack", "Death"]
	_test_char("res://assets/models/units/quaternius_cc0/knight_guard.glb", null, g_clips)

	if _failed:
		printerr("ANIM VERIFY TEST FAILED")
		quit(1)
		return
	print("PASS: ALL 6 CHARACTERS x ALL REQUIRED ANIMATIONS VERIFIED")
	quit(0)
