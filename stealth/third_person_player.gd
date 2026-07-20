class_name ThirdPersonPlayer
extends CharacterBody3D

signal stance_changed(crouched: bool)

const AGENT_47_SCENE: PackedScene = preload("res://assets/characters/agent_47.glb")
const HUMANOID_ANIMATION_SCENE: PackedScene = preload("res://assets/animations/quaternius_universal/animation_library_standard.glb")
const STANDING_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.2
const CROUCH_TRANSITION_SECONDS := 0.2

@export var walk_speed := 4.0
@export var run_speed := 6.5
@export var sprint_speed := 9.0
@export var crouch_speed := 2.3
@export var jump_velocity := 8.0
@export var mouse_sensitivity := 0.0025
@export var weapon := WeaponDefinition.new()

var crouched := false
var aiming := false
var shoulder_side := 1.0
var in_cover := false
var last_footstep_position := Vector3.ZERO
var shot_cooldown := 0.0
var director: AlertDirector
var pivot: Node3D
var camera: Camera3D
var camera_probe: SpringArm3D
var model: Node3D
var agent_skeleton: Skeleton3D
var animation_retargeter: HumanoidAnimationRetargeter
var collision_shape: CollisionShape3D
var player_capsule: CapsuleShape3D
var crouch_blend := 0.0
var action_animation_time := 0.0

func _ready() -> void:
	add_to_group("player")
	director = get_tree().get_first_node_in_group("alert_director") as AlertDirector
	_build_body()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	last_footstep_position = global_position

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pivot.rotation.x = clampf(pivot.rotation.x - event.relative.y * mouse_sensitivity, -1.05, 0.65)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	shot_cooldown = maxf(shot_cooldown - delta, 0.0)
	action_animation_time = maxf(action_animation_time - delta, 0.0)
	aiming = Input.is_action_pressed("ads")
	if Input.is_action_just_pressed("crouch"):
		if crouched:
			if _can_stand():
				crouched = false
				stance_changed.emit(false)
		else:
			crouched = true
			stance_changed.emit(true)
	_update_crouch(delta)
	if Input.is_action_just_pressed("swap_shoulder"):
		shoulder_side *= -1.0
	if Input.is_action_just_pressed("cover"):
		in_cover = not in_cover
	if Input.is_action_just_pressed("takedown"):
		_try_takedown()
	if Input.is_action_pressed("fire") and aiming:
		_fire()
	var input := Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	var speed := crouch_speed if crouched else (sprint_speed if Input.is_action_pressed("sprint") else (run_speed if input.length() > 0.7 else walk_speed))
	if in_cover:
		direction = direction.slide(-transform.basis.z)
		speed = minf(speed, walk_speed)
	velocity.x = move_toward(velocity.x, direction.x * speed, 25.0 * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, 25.0 * delta)
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	var was_on_floor := is_on_floor()
	move_and_slide()
	_update_agent_animation_state(input.length(), not was_on_floor and is_on_floor())
	_update_camera()
	_emit_footsteps(speed)

func _fire() -> void:
	if shot_cooldown > 0.0:
		return
	shot_cooldown = 1.0 / weapon.fire_rate
	var center := get_viewport().get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(center)
	var direction := camera.project_ray_normal(center)
	var spread := deg_to_rad(weapon.spread_degrees)
	direction = direction.rotated(camera.global_basis.x, randf_range(-spread, spread)).rotated(camera.global_basis.y, randf_range(-spread, spread))
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 100.0)
	query.exclude = [get_rid()]
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		var collider: Object = result.collider
		var event := DamageEvent.new(self, DamageEvent.HitZone.TORSO, weapon.damage, false, result.position)
		if collider.has_method("receive_hit"):
			collider.receive_hit(event)
		elif collider.has_method("receive_damage"):
			collider.receive_damage(event)
	if director:
		director.emit_stimulus(StimulusEvent.new(StimulusEvent.Kind.GUNSHOT, global_position, weapon.noise_radius, self))
	if animation_retargeter:
		animation_retargeter.play_one_shot("Pistol_Shoot")
		action_animation_time = 0.14

func _try_takedown() -> void:
	var best: Node3D
	var best_distance := 2.2
	for guard in get_tree().get_nodes_in_group("guards"):
		if not guard is Node3D or not guard.has_method("can_be_takedown"):
			continue
		var distance := global_position.distance_to(guard.global_position)
		if distance < best_distance and guard.can_be_takedown(self):
			best = guard
			best_distance = distance
	if best:
		best.non_lethal_takedown(self)

func _emit_footsteps(speed: float) -> void:
	if director and is_on_floor() and global_position.distance_to(last_footstep_position) > (2.2 if crouched else 1.5):
		last_footstep_position = global_position
		director.emit_stimulus(StimulusEvent.new(StimulusEvent.Kind.FOOTSTEP, global_position, 3.0 if crouched else 7.0 + speed * 0.5, self))

func _update_camera() -> void:
	var desired := shoulder_side * (0.45 if aiming else 0.8)
	camera.position.x = lerpf(camera.position.x, desired, 0.18)
	camera_probe.spring_length = lerpf(camera_probe.spring_length, 2.2 if aiming else 4.0, 0.15)

func _build_body() -> void:
	collision_shape = CollisionShape3D.new()
	player_capsule = CapsuleShape3D.new()
	player_capsule.radius = 0.38
	player_capsule.height = STANDING_HEIGHT
	collision_shape.shape = player_capsule
	collision_shape.position.y = STANDING_HEIGHT * 0.5
	add_child(collision_shape)
	model = Node3D.new()
	model.name = "Agent47Visual"
	add_child(model)
	var agent_47 := AGENT_47_SCENE.instantiate()
	agent_47.name = "Agent47Model"
	# The source model faces +Z, while this controller moves forward along -Z.
	# Its mesh is already authored at roughly 1.815 m with its feet at Y = 0.
	agent_47.rotation.y = PI
	model.add_child(agent_47)
	agent_skeleton = _find_skeleton(agent_47)
	animation_retargeter = HumanoidAnimationRetargeter.new()
	animation_retargeter.name = "Agent47AnimationRetargeter"
	add_child(animation_retargeter)
	animation_retargeter.setup(agent_skeleton, HUMANOID_ANIMATION_SCENE)
	pivot = Node3D.new()
	pivot.position.y = 1.55
	add_child(pivot)
	camera_probe = SpringArm3D.new()
	camera_probe.spring_length = 4.0
	camera_probe.margin = 0.15
	# Prevent the camera boom from retracting against the player's own collider.
	# Without this exclusion, tiny camera movements can put the camera inside the
	# player model and make the whole 3D view appear to flash black.
	camera_probe.add_excluded_object(get_rid())
	pivot.add_child(camera_probe)
	camera = Camera3D.new()
	camera.position.x = 0.8
	camera.current = true
	camera_probe.add_child(camera)

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null

func _update_crouch(delta: float) -> void:
	var target_blend := 1.0 if crouched else 0.0
	crouch_blend = move_toward(crouch_blend, target_blend, delta / CROUCH_TRANSITION_SECONDS)
	var current_height := lerpf(STANDING_HEIGHT, CROUCH_HEIGHT, crouch_blend)
	player_capsule.height = current_height
	collision_shape.position.y = current_height * 0.5
	pivot.position.y = lerpf(1.55, 1.05, crouch_blend)

func _can_stand() -> bool:
	var standing_shape := CapsuleShape3D.new()
	standing_shape.radius = player_capsule.radius
	standing_shape.height = STANDING_HEIGHT
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_shape
	query.transform = Transform3D(global_transform.basis, global_position + global_transform.basis.y * (STANDING_HEIGHT * 0.5))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	return get_world_3d().direct_space_state.collide_shape(query, 1).is_empty()

func _update_agent_animation_state(input_strength: float, just_landed: bool) -> void:
	if not animation_retargeter or not animation_retargeter.ready_to_animate:
		return
	if just_landed:
		animation_retargeter.play_one_shot("Jump_Land", 0.08)
		action_animation_time = 0.22
		return
	if action_animation_time > 0.0:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		animation_retargeter.play_animation("Jump_Start" if velocity.y > 1.0 else "Jump", 0.12)
	elif crouched:
		animation_retargeter.play_animation("Crouch_Fwd" if input_strength > 0.05 else "Crouch_Idle", 0.18, clampf(horizontal_speed / crouch_speed, 0.75, 1.3))
	elif aiming and horizontal_speed < 0.25:
		animation_retargeter.play_animation("Pistol_Idle", 0.16)
	elif horizontal_speed < 0.2:
		animation_retargeter.play_animation("Idle", 0.2)
	elif Input.is_action_pressed("sprint"):
		animation_retargeter.play_animation("Sprint", 0.16, clampf(horizontal_speed / sprint_speed, 0.75, 1.25))
	elif input_strength > 0.7:
		animation_retargeter.play_animation("Jog_Fwd", 0.16, clampf(horizontal_speed / run_speed, 0.75, 1.25))
	else:
		animation_retargeter.play_animation("Walk", 0.18, clampf(horizontal_speed / walk_speed, 0.7, 1.3))
