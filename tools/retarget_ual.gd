extends SceneTree

## Retargets ONLY the needed RTS animations from Quaternius Universal Animation Library
## (AnimationLibrary_Godot_Standard.glb) onto the Quaternius modular villager/worker rig
## and saves a reusable Godot AnimationLibrary: res://assets/animations/universal/rts_villager_anims.tres

const UAL_PATH := "res://assets/animations/universal/AnimationLibrary_Godot_Standard.glb"
const REF_UNIT_PATH := "res://assets/models/units/quaternius_cc0/farmer_male.glb"
const OUT_LIB_PATH := "res://assets/animations/universal/rts_villager_anims.tres"

const NEEDED_CLIPS := [
	"Idle",
	"Walk",
	"Jog_Fwd",
	"Interact",
	"Fixing_Kneeling",
	"PickUp_Table",
	"Sword_Idle",
	"Sword_Attack",
	"Hit_Chest",
	"Death01",
]

const LOOP_CLIPS := ["Idle", "Walk", "Jog_Fwd", "Interact", "Fixing_Kneeling", "Sword_Idle"]

const BONE_MAP := {
	"DEF-hips": "Hips",
	"DEF-spine.001": "Abdomen",
	"DEF-spine.002": "Torso",
	"DEF-spine.003": "Chest",
	"DEF-neck": "Neck",
	"DEF-head": "Head",
	"DEF-shoulder.L": "Shoulder.L",
	"DEF-upper_arm.L": "UpperArm.L",
	"DEF-forearm.L": "LowerArm.L",
	"DEF-hand.L": "Hand.L",
	"DEF-shoulder.R": "Shoulder.R",
	"DEF-upper_arm.R": "UpperArm.R",
	"DEF-forearm.R": "LowerArm.R",
	"DEF-hand.R": "Hand.R",
	"DEF-thigh.L": "UpperLeg.L",
	"DEF-shin.L": "LowerLeg.L",
	"DEF-foot.L": "Foot.L",
	"DEF-thigh.R": "UpperLeg.R",
	"DEF-shin.R": "LowerLeg.R",
	"DEF-foot.R": "Foot.R",
}


func _global_rest_rot(sk: Skeleton3D, bone_idx: int) -> Quaternion:
	var q := Quaternion.IDENTITY
	var cur := bone_idx
	while cur >= 0:
		q = sk.get_bone_rest(cur).basis.get_rotation_quaternion() * q
		cur = sk.get_bone_parent(cur)
	return q


func _init() -> void:
	var ual_scene := (load(UAL_PATH) as PackedScene).instantiate() as Node3D
	var ref_scene := (load(REF_UNIT_PATH) as PackedScene).instantiate() as Node3D

	var ual_sk := ual_scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ref_sk := ref_scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ual_ap := ual_scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer

	var sk_path_str := String(ref_scene.get_path_to(ref_sk))
	print("Target Skeleton path: ", sk_path_str)

	var out_lib := AnimationLibrary.new()
	var kept := 0

	for clip_name in NEEDED_CLIPS:
		if not ual_ap.has_animation(clip_name):
			printerr("SKIP missing clip: ", clip_name)
			continue
		var src_anim := ual_ap.get_animation(clip_name)
		var dst_anim := Animation.new()
		dst_anim.length = src_anim.length
		dst_anim.loop_mode = Animation.LOOP_LINEAR if LOOP_CLIPS.has(clip_name) else Animation.LOOP_NONE

		for ti in range(src_anim.get_track_count()):
			var ttype := src_anim.track_get_type(ti)
			if ttype != Animation.TYPE_ROTATION_3D:
				continue
			var np := src_anim.track_get_path(ti)
			if np.get_subname_count() == 0:
				continue
			var src_bone := String(np.get_subname(0))
			if not BONE_MAP.has(src_bone):
				continue
			var dst_bone: String = BONE_MAP[src_bone]
			var src_idx := ual_sk.find_bone(src_bone)
			var dst_idx := ref_sk.find_bone(dst_bone)
			if src_idx < 0 or dst_idx < 0:
				continue

			# Rest-space retargeting: transfer delta rotation via global rest frames
			var src_rest_l := ual_sk.get_bone_rest(src_idx).basis.get_rotation_quaternion()
			var dst_rest_l := ref_sk.get_bone_rest(dst_idx).basis.get_rotation_quaternion()
			var src_glob_r := _global_rest_rot(ual_sk, src_idx)
			var dst_glob_r := _global_rest_rot(ref_sk, dst_idx)
			# Convert delta from src local frame -> global frame -> dst local frame
			var src_parent_g := _global_rest_rot(ual_sk, ual_sk.get_bone_parent(src_idx))
			var dst_parent_g := _global_rest_rot(ref_sk, ref_sk.get_bone_parent(dst_idx))

			var new_ti := dst_anim.add_track(Animation.TYPE_ROTATION_3D)
			dst_anim.track_set_path(new_ti, NodePath("%s:%s" % [sk_path_str, dst_bone]))
			var kcount := src_anim.track_get_key_count(ti)
			for ki in range(kcount):
				var kt := src_anim.track_get_key_time(ti, ki)
				var src_q: Quaternion = src_anim.track_get_key_value(ti, ki)
				# Local delta applied in global space
				var src_local_delta := src_q * src_rest_l.inverse()
				var global_delta := src_parent_g * src_local_delta * src_parent_g.inverse()
				var dst_local_delta := dst_parent_g.inverse() * global_delta * dst_parent_g
				var dst_q := (dst_local_delta * dst_rest_l).normalized()
				dst_anim.rotation_track_insert_key(new_ti, kt, dst_q)

		out_lib.add_animation(clip_name, dst_anim)
		kept += 1
		print("RETARGETED: ", clip_name, " (", dst_anim.get_track_count(), " bone tracks, ", snappedf(dst_anim.length, 0.01), " s)")

	var err := ResourceSaver.save(out_lib, OUT_LIB_PATH)
	if err != OK:
		printerr("FAIL: save AnimationLibrary err=", err)
		quit(1)
		return
	print("SAVED AnimationLibrary (", kept, " clips): ", OUT_LIB_PATH)
	ual_scene.free()
	ref_scene.free()
	quit(0)
