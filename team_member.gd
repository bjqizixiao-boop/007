extends CharacterBody3D

@export var target_path: NodePath
@export var formation_offset := Vector3.ZERO
@export var move_speed := 7.0
@export var stop_distance := 1.4

var gravity := ProjectSettings.get_setting("physics/3d/default_gravity") as float
var target: Node3D

func _ready() -> void:
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.7
	collision_layer = 0
	collision_mask = 1
	if target_path != NodePath():
		target = get_node_or_null(target_path) as Node3D
	add_to_group("squad")

func _physics_process(delta: float) -> void:
	if !target:
		_apply_gravity(delta)
		move_and_slide()
		return

	var desired_position := target.to_global(formation_offset)
	var to_desired := desired_position - global_position
	to_desired.y = 0.0

	if to_desired.length() > stop_distance:
		var direction := to_desired.normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)

	_apply_gravity(delta)
	move_and_slide()

func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta
