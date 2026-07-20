class_name HumanoidAnimationRetargeter
extends Node

const BONE_MAP := [
	["DEF-hips", "mixamorig_Hips_01"],
	["DEF-spine.001", "mixamorig_Spine_02"],
	["DEF-spine.002", "mixamorig_Spine1_03"],
	["DEF-spine.003", "mixamorig_Spine2_04"],
	["DEF-neck", "mixamorig_Neck_05"],
	["DEF-head", "mixamorig_Head_06"],
	["DEF-shoulder.L", "mixamorig_LeftShoulder_08"],
	["DEF-upper_arm.L", "mixamorig_LeftArm_09"],
	["DEF-forearm.L", "mixamorig_LeftForeArm_010"],
	["DEF-hand.L", "mixamorig_LeftHand_011"],
	["DEF-shoulder.R", "mixamorig_RightShoulder_032"],
	["DEF-upper_arm.R", "mixamorig_RightArm_033"],
	["DEF-forearm.R", "mixamorig_RightForeArm_034"],
	["DEF-hand.R", "mixamorig_RightHand_035"],
	["DEF-thigh.L", "mixamorig_LeftUpLeg_056"],
	["DEF-shin.L", "mixamorig_LeftLeg_057"],
	["DEF-foot.L", "mixamorig_LeftFoot_058"],
	["DEF-toe.L", "mixamorig_LeftToeBase_059"],
	["DEF-thigh.R", "mixamorig_RightUpLeg_00"],
	["DEF-shin.R", "mixamorig_RightLeg_061"],
	["DEF-foot.R", "mixamorig_RightFoot_062"],
	["DEF-toe.R", "mixamorig_RightToeBase_063"],
]

var target_skeleton: Skeleton3D
var source_skeleton: Skeleton3D
var animation_player: AnimationPlayer
var mapped_bones: Array[Dictionary] = []
var current_animation := ""
var retarget_scale := 1.0
var ready_to_animate := false
var running_arm_spacing := 0.0

func setup(target: Skeleton3D, animation_scene: PackedScene) -> void:
	target_skeleton = target
	var source_root := animation_scene.instantiate()
	source_root.name = "QuaterniusAnimationSource"
	add_child(source_root)
	_hide_source_geometry(source_root)
	source_skeleton = _find_node_of_type(source_root, "Skeleton3D") as Skeleton3D
	animation_player = _find_node_of_type(source_root, "AnimationPlayer") as AnimationPlayer
	if not target_skeleton or not source_skeleton or not animation_player:
		push_error("Agent 47 animation retargeting could not find both skeletons and AnimationPlayer.")
		return
	_build_mapping()
	animation_player.playback_default_blend_time = 0.18
	play_animation("Idle", 0.0)
	ready_to_animate = not mapped_bones.is_empty()

func _process(delta: float) -> void:
	if ready_to_animate:
		_apply_retargeted_pose()
		var spacing_target := 0.0
		if current_animation == "Jog_Fwd":
			spacing_target = 0.1
		elif current_animation == "Sprint":
			spacing_target = 0.14
		running_arm_spacing = move_toward(running_arm_spacing, spacing_target, delta * 0.7)
		_apply_running_arm_spacing()

func play_animation(animation_name: String, blend_time := 0.18, speed := 1.0) -> void:
	if not animation_player or animation_name == current_animation:
		if animation_player:
			animation_player.speed_scale = speed
		return
	if not animation_player.has_animation(animation_name):
		push_warning("Missing Quaternius animation: %s" % animation_name)
		return
	current_animation = animation_name
	animation_player.speed_scale = speed
	animation_player.play(animation_name, blend_time)

func play_one_shot(animation_name: String, blend_time := 0.08) -> void:
	if not animation_player or not animation_player.has_animation(animation_name):
		return
	current_animation = animation_name
	animation_player.speed_scale = 1.0
	animation_player.play(animation_name, blend_time)

func _build_mapping() -> void:
	mapped_bones.clear()
	for names in BONE_MAP:
		var source_index := source_skeleton.find_bone(names[0])
		var target_index := target_skeleton.find_bone(names[1])
		if source_index >= 0 and target_index >= 0:
			mapped_bones.append({"source": source_index, "target": target_index})
	var source_hips := source_skeleton.find_bone("DEF-hips")
	var source_head := source_skeleton.find_bone("DEF-head")
	var target_hips := target_skeleton.find_bone("mixamorig_Hips_01")
	var target_head := target_skeleton.find_bone("mixamorig_Head_06")
	if min(source_hips, source_head, target_hips, target_head) >= 0:
		var source_height := source_skeleton.get_bone_global_rest(source_hips).origin.distance_to(source_skeleton.get_bone_global_rest(source_head).origin)
		var target_height := target_skeleton.get_bone_global_rest(target_hips).origin.distance_to(target_skeleton.get_bone_global_rest(target_head).origin)
		if source_height > 0.001:
			retarget_scale = target_height / source_height

func _apply_retargeted_pose() -> void:
	var calculated_poses := {}
	for pair in mapped_bones:
		var source_index: int = pair.source
		var target_index: int = pair.target
		var source_rest := source_skeleton.get_bone_global_rest(source_index)
		var source_pose := source_skeleton.get_bone_global_pose(source_index)
		var target_rest := target_skeleton.get_bone_global_rest(target_index)
		var rotation_delta := source_pose.basis.orthonormalized() * source_rest.basis.orthonormalized().inverse()
		var desired_basis := (rotation_delta * target_rest.basis).orthonormalized()
		var target_parent := target_skeleton.get_bone_parent(target_index)
		var desired_origin := target_rest.origin
		if target_parent >= 0:
			var parent_pose: Transform3D = calculated_poses.get(target_parent, target_skeleton.get_bone_global_pose(target_parent))
			desired_origin = (parent_pose * target_skeleton.get_bone_rest(target_index)).origin
		if source_skeleton.get_bone_name(source_index) == "DEF-hips":
			desired_origin = target_rest.origin + (source_pose.origin - source_rest.origin) * retarget_scale
		var desired_pose := Transform3D(desired_basis, desired_origin)
		target_skeleton.set_bone_global_pose(target_index, desired_pose)
		calculated_poses[target_index] = desired_pose

func _apply_running_arm_spacing() -> void:
	if running_arm_spacing <= 0.001:
		return
	var left_shoulder := target_skeleton.find_bone("mixamorig_LeftShoulder_08")
	var right_shoulder := target_skeleton.find_bone("mixamorig_RightShoulder_032")
	if left_shoulder < 0 or right_shoulder < 0:
		return
	var shoulder_line := target_skeleton.get_bone_global_pose(left_shoulder).origin.direction_to(target_skeleton.get_bone_global_pose(right_shoulder).origin)
	if shoulder_line.is_zero_approx():
		return
	_adjust_running_arm("mixamorig_LeftArm_09", "mixamorig_LeftForeArm_010", "mixamorig_LeftHand_011", -shoulder_line)
	_adjust_running_arm("mixamorig_RightArm_033", "mixamorig_RightForeArm_034", "mixamorig_RightHand_035", shoulder_line)

func _adjust_running_arm(upper_arm_name: String, forearm_name: String, hand_name: String, outward_direction: Vector3) -> void:
	var upper_arm := target_skeleton.find_bone(upper_arm_name)
	var forearm := target_skeleton.find_bone(forearm_name)
	var hand := target_skeleton.find_bone(hand_name)
	if upper_arm < 0 or forearm < 0 or hand < 0:
		return
	var upper_pose := target_skeleton.get_bone_global_pose(upper_arm)
	var forearm_pose := target_skeleton.get_bone_global_pose(forearm)
	var current_direction := upper_pose.origin.direction_to(forearm_pose.origin)
	if current_direction.is_zero_approx():
		return
	# Follow the rig's shoulder line instead of assuming a fixed world-space left/right axis.
	var desired_direction := (current_direction + outward_direction * running_arm_spacing).normalized()
	var outward_rotation := Quaternion(current_direction, desired_direction)
	upper_pose.basis = (Basis(outward_rotation) * upper_pose.basis).orthonormalized()
	target_skeleton.set_bone_global_pose(upper_arm, upper_pose)
	target_skeleton.force_update_bone_child_transform(upper_arm)

	# Preserve the authored bend, correcting only elbows that become too straight or too folded.
	forearm_pose = target_skeleton.get_bone_global_pose(forearm)
	var hand_pose := target_skeleton.get_bone_global_pose(hand)
	var upper_direction := upper_pose.origin.direction_to(forearm_pose.origin)
	var forearm_direction := forearm_pose.origin.direction_to(hand_pose.origin)
	if not upper_direction.is_zero_approx() and not forearm_direction.is_zero_approx():
		var bend_angle := acos(clampf(upper_direction.dot(forearm_direction), -1.0, 1.0))
		var natural_angle := clampf(bend_angle, deg_to_rad(80.0), deg_to_rad(100.0))
		if not is_equal_approx(bend_angle, natural_angle):
			var bend_axis := upper_direction.cross(forearm_direction).normalized()
			if not bend_axis.is_zero_approx():
				var constrained_direction := upper_direction.rotated(bend_axis, natural_angle)
				var correction_weight := clampf(running_arm_spacing / 0.14, 0.0, 1.0)
				var softened_direction := forearm_direction.slerp(constrained_direction, correction_weight).normalized()
				var elbow_rotation := Quaternion(forearm_direction, softened_direction)
				forearm_pose.basis = (Basis(elbow_rotation) * forearm_pose.basis).orthonormalized()
				target_skeleton.set_bone_global_pose(forearm, forearm_pose)
				target_skeleton.force_update_bone_child_transform(forearm)

	# Relax the wrist toward its neutral rest relationship with the animated forearm.
	forearm_pose = target_skeleton.get_bone_global_pose(forearm)
	hand_pose = target_skeleton.get_bone_global_pose(hand)
	var forearm_rest := target_skeleton.get_bone_global_rest(forearm)
	var hand_rest := target_skeleton.get_bone_global_rest(hand)
	var neutral_hand_basis := (forearm_pose.basis * forearm_rest.basis.inverse() * hand_rest.basis).orthonormalized()
	var wrist_weight := 0.22 * clampf(running_arm_spacing / 0.14, 0.0, 1.0)
	var relaxed_wrist := hand_pose.basis.get_rotation_quaternion().slerp(neutral_hand_basis.get_rotation_quaternion(), wrist_weight)
	hand_pose.basis = Basis(relaxed_wrist)
	target_skeleton.set_bone_global_pose(hand, hand_pose)

func _hide_source_geometry(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).visible = false
	for child in node.get_children():
		_hide_source_geometry(child)

func _find_node_of_type(node: Node, type_name: String) -> Node:
	if node.is_class(type_name):
		return node
	for child in node.get_children():
		var found := _find_node_of_type(child, type_name)
		if found:
			return found
	return null
