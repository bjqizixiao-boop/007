extends CharacterBody3D

const SPEED = 10.0
const JUMP_VELOCITY = 5
const mouse_sensitivity = 0.002

@onready var main = $"../main"
@onready var camera = $Camera3D
@onready var interaction_ray: RayCast3D = $Camera3D/InteractionRayCast3D
@onready var interaction_prompt: Label = $"../InteractionUI/Prompt"

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var last_safe_position: Vector3

func _ready():
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.7
	safe_margin = 0.03
	last_safe_position = global_position

func _input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clampf(camera.rotation.x, -deg_to_rad(70), deg_to_rad(70))

func _physics_process(delta):
	if global_position.y < -10.0:
		global_position = last_safe_position
		velocity = Vector3.ZERO

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	if Input.is_action_just_pressed("fire"):
		main.shoot()
	if Input.is_action_just_pressed("reload"):
		main.reload()
	if Input.is_action_just_pressed("ads"):
		main.ads_func()
	if Input.is_action_just_pressed("inspect"):
		main.draw()
	if Input.is_action_just_pressed("interact"):
		_interact_with_target()

	var input_dir = Input.get_vector("left", "right", "forward", "backward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	if is_on_floor():
		last_safe_position = global_position
	_update_interaction_prompt()
	main.idle()

func _get_interactable() -> Node:
	if not interaction_ray.is_colliding():
		return null
	var target := interaction_ray.get_collider()
	if target and target.has_method("interact"):
		return target
	return null

func _interact_with_target() -> void:
	var target := _get_interactable()
	if target:
		target.interact()

func _update_interaction_prompt() -> void:
	var target := _get_interactable()
	interaction_prompt.visible = target != null
	if target:
		interaction_prompt.text = target.get_interaction_text() if target.has_method("get_interaction_text") else "E - Interact"

