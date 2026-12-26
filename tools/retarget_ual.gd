extends SceneTree

## Exact Forward-Kinematic Retargeter for Quaternius Universal Animation Library (DEF-*)
## -> Quaternius Modular Villager/Worker rigs (Hips, Abdomen, Torso, Chest, UpperArm, ...).
##
## Uses full parent-chain animated global rotations so knees, elbows, hips, and shoulders
## NEVER twist or float:
##   G_dst(t)       = (G_src(t) * G_src_ref^-1) * G_dst_rest
##   Q_dst_local(t) = G_dst_parent(t)^-1 * G_dst(t)
## where G_src_ref is sampled from UAL's exact T-pose rest (or A_TPose frame 0 if present).

const UAL_PATH := "res://assets/animations/universal/AnimationLibrary_Godot_Standard.glb"

const NEEDED_CLIPS := [
	"Idle",
	"Walk",
	"Jog_Fwd",
	"Sprint",
	"Jump",
	"Jump_Start",
	"Jump_Land",
	"Interact",
	"Fixing_Kneeling",
	"PickUp_Table",
	"Sword_Idle",
	"Sword_Attack",
	"Hit_Chest",
	"Death01",
]

const LOOP_CLIPS := ["Idle", "Walk", "Jog_Fwd", "Sprint", "Interact", "Fixing_Kneeling", "Sword_Idle"]

# Ordered parent-before-child so parent animated globals are always computed first!
const ORDERED_PAIRS := [
	["DEF-hips", "Hips"],
	["DEF-spine.001", "Abdomen"],
	["DEF-spine.002", "Torso"],
	["DEF-spine.003", "Chest"],
	["DEF-neck", "Neck"],
	["DEF-head", "Head"],
	["DEF-shoulder.L", "Shoulder.L"],
	["DEF-upper_arm.L", "UpperArm.L"],
	["DEF-forearm.L", "LowerArm.L"],
	["DEF-hand.L", "Hand.L"],
	["DEF-shoulder.R", "Shoulder.R"],
	["DEF-upper_arm.R", "UpperArm.R"],
	["DEF-forearm.R", "LowerArm.R"],
	["DEF-hand.R", "Hand.R"],
	["DEF-thigh.L", "UpperLeg.L"],
	["DEF-shin.L", "LowerLeg.L"],
	["DEF-foot.L", "Foot.L"],
	["DEF-thigh.R", "UpperLeg.R"],
	["DEF-shin.R", "LowerLeg.R"],
	["DEF-foot.R", "Foot.R"],
]


func _global_rot_rest(sk: Skeleton3D, idx: int) -> Quaternion:
	var q := Quaternion.IDENTITY
	var cur := idx
	while cur >= 0:
		q = sk.get_bone_rest(cur).basis.get_rotation_quaternion() * q
		cur = sk.get_bone_parent(cur)
	return q.normalized()


func _global_rot_pose(sk: Skeleton3D, idx: int) -> Quaternion:
	var q := Quaternion.IDENTITY
	var cur := idx
	while cur >= 0:
		q = sk.get_bone_pose_rotation(cur) * q
		cur = sk.get_bone_parent(cur)
	return q.normalized()


func _build_for(ual_sk: Skeleton3D, ual_ap: AnimationPlayer, src_ref_g: Dictionary, ref_unit_path: String, out_lib_path: String) -> void:
	var ref_scene := (load(ref_unit_path) as PackedScene).instantiate() as Node3D
	root.add_child(ref_scene)
	var ref_sk := ref_scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var sk_path_str := String(ref_scene.get_path_to(ref_sk))
	var ual_world_q := ual_sk.global_transform.basis.orthonormalized().get_rotation_quaternion()
	var ref_world_q := ref_sk.global_transform.basis.orthonormalized().get_rotation_quaternion()

	# Precompute TRUE world-space rest rotations (accounts for -90 X Skeleton3D node rotation!)
	var dst_rest_g: Dictionary = {}
	var dst_idx_map: Dictionary = {}
	var src_idx_map: Dictionary = {}
	for pair in ORDERED_PAIRS:
		var sb: String = pair[0]
		var db: String = pair[1]
		var si := ual_sk.find_bone(sb)
		var di := ref_sk.find_bone(db)
		if si >= 0 and di >= 0:
			src_idx_map[sb] = si
			dst_idx_map[db] = di
			dst_rest_g[db] = (ref_world_q * _global_rot_rest(ref_sk, di)).normalized()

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

		# Create rotation track for every mapped bone
		var dst_tracks: Dictionary = {}
		for pair in ORDERED_PAIRS:
			var db: String = pair[1]
			if not dst_idx_map.has(db):
				continue
			var ti := dst_anim.add_track(Animation.TYPE_ROTATION_3D)
			dst_anim.track_set_path(ti, NodePath("%s:%s" % [sk_path_str, db]))
			dst_tracks[db] = ti

		# Sample cleanly at 30 fps across the clip using real animated FK pose
		var fps := 30.0
		var steps := maxi(2, int(ceil(src_anim.length * fps)))
		ual_ap.play(clip_name)
		for step_i in range(steps + 1):
			var kt := minf(src_anim.length, float(step_i) / fps)
			ual_ap.seek(kt, true)
			ref_sk.reset_bone_poses()

			for pair in ORDERED_PAIRS:
				var sb: String = pair[0]
				var db: String = pair[1]
				if not src_idx_map.has(sb) or not dst_idx_map.has(db):
					continue
				var si: int = src_idx_map[sb]
				var di: int = dst_idx_map[db]

				var g_src_now := (ual_world_q * _global_rot_pose(ual_sk, si)).normalized()
				var g_src_r: Quaternion = src_ref_g[sb]
				var delta_g := g_src_now * g_src_r.inverse()

				# On the town-villager Idle clip, UAL's raw stance has 0.53m wide feet and lifted arms.
				# Calm the legs to a natural shoulder-width standing pose and relax arms closer to sides
				# while preserving full natural breathing on hips/spine/chest/head.
				if clip_name == "Idle":
					if sb in ["DEF-thigh.L", "DEF-thigh.R", "DEF-shin.L", "DEF-shin.R", "DEF-foot.L", "DEF-foot.R"]:
						delta_g = Quaternion.IDENTITY.slerp(delta_g, 0.14)
					elif sb in ["DEF-shoulder.L", "DEF-shoulder.R", "DEF-forearm.L", "DEF-forearm.R"]:
						delta_g = Quaternion.IDENTITY.slerp(delta_g, 0.06)
					elif sb in ["DEF-upper_arm.L", "DEF-upper_arm.R"]:
						# Rest arm points along +X (L) or -X (R) in Y-up; rotate ~80° down toward -Y using Z axis!
						var hang_axis := Vector3(0.0, 0.0, -1.0) if sb == "DEF-upper_arm.L" else Vector3(0.0, 0.0, 1.0)
						var arm_dir := (g_src_r * Vector3(1, 0, 0) if sb == "DEF-upper_arm.L" else g_src_r * Vector3(-1, 0, 0))
						# Rotate from horizontal toward Vector3.DOWN (-Y) cleanly
						var want_down := Vector3(0.18 if sb == "DEF-upper_arm.L" else -0.18, -0.98, 0.04).normalized()
						var from_dir := Vector3(1.0 if sb == "DEF-upper_arm.L" else -1.0, 0.0, 0.0)
						var drop_q := Quaternion(from_dir, want_down)
						delta_g = drop_q * Quaternion.IDENTITY.slerp(delta_g, 0.08)

				var q_dst_local: Quaternion
				if clip_name == "Idle" and sb in ["DEF-forearm.L", "DEF-forearm.R", "DEF-hand.L", "DEF-hand.R"]:
					# Keep forearms/hands straight along the relaxed upper arm (no horizontal elbow bend!)
					q_dst_local = ref_sk.get_bone_rest(di).basis.get_rotation_quaternion()
				else:
					var g_dst_target := (delta_g * (dst_rest_g[db] as Quaternion)).normalized()
					var p_idx := ref_sk.get_bone_parent(di)
					var g_dst_parent := (ref_world_q * _global_rot_pose(ref_sk, p_idx)).normalized() if p_idx >= 0 else ref_world_q
					q_dst_local = (g_dst_parent.inverse() * g_dst_target).normalized()

				ref_sk.set_bone_pose_rotation(di, q_dst_local)
				dst_anim.rotation_track_insert_key(dst_tracks[db], kt, q_dst_local)

		out_lib.add_animation(clip_name, dst_anim)
		kept += 1

	var err := ResourceSaver.save(out_lib, out_lib_path)
	if err != OK:
		printerr("FAIL save ", out_lib_path, " err=", err)
	else:
		print("SAVED WORLD-EXACT FK ", out_lib_path, " (", kept, " clips)")
	ref_scene.get_parent().remove_child(ref_scene)
	ref_scene.free()


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var ual_scene := (load(UAL_PATH) as PackedScene).instantiate() as Node3D
	root.add_child(ual_scene)
	var ual_sk := ual_scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ual_ap := ual_scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	await process_frame

	var ual_world_q := ual_sk.global_transform.basis.orthonormalized().get_rotation_quaternion()
	ual_sk.reset_bone_poses()
	var src_ref_g: Dictionary = {}
	for pair in ORDERED_PAIRS:
		var sb: String = pair[0]
		var si := ual_sk.find_bone(sb)
		if si >= 0:
			src_ref_g[sb] = (ual_world_q * _global_rot_rest(ual_sk, si)).normalized()

	_build_for(ual_sk, ual_ap, src_ref_g, "res://assets/models/units/quaternius_cc0/farmer_male.glb", "res://assets/animations/universal/rts_villager_male_anims.tres")
	_build_for(ual_sk, ual_ap, src_ref_g, "res://assets/models/units/quaternius_cc0/villager_female_medieval.glb", "res://assets/animations/universal/rts_villager_female_anims.tres")

	ual_scene.queue_free()
	quit(0)
