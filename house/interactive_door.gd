class_name InteractiveDoor
extends AnimatableBody3D

@export var door_width := 3.0
@export var door_height := 3.0
@export var door_thickness := 0.22
@export var open_angle_degrees := -100.0
@export var interaction_name := "Door"

var is_open := false
var _motion_tween: Tween


func _ready() -> void:
	sync_to_physics = true
	_build_door()


func interact() -> void:
	is_open = not is_open
	if _motion_tween and _motion_tween.is_valid():
		_motion_tween.kill()
	var target_angle := deg_to_rad(open_angle_degrees if is_open else 0.0)
	_motion_tween = create_tween()
	_motion_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion_tween.tween_property(self, "rotation:y", target_angle, 0.55)


func request_ai_open(_requester: Node) -> bool:
	if not is_open:
		interact()
	return true


func get_interaction_text() -> String:
	return "E - %s %s" % ["Close" if is_open else "Open", interaction_name]


func _build_door() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.56, 0.38, 1.0)
	material.albedo_texture = load("res://assets/materials/door_wood/brown_planks_04_diff_1k.jpg")
	material.normal_enabled = true
	material.normal_texture = load("res://assets/materials/door_wood/brown_planks_04_nor_gl_1k.jpg")
	material.roughness_texture = load("res://assets/materials/door_wood/brown_planks_04_rough_1k.jpg")
	material.roughness = 0.62

	var inset_material := material.duplicate() as StandardMaterial3D
	inset_material.albedo_color = Color(0.46, 0.31, 0.19, 1.0)
	var center_x := door_width * 0.5
	var stile_width := door_width * 0.14
	var rail_height := door_height * 0.105
	# A modeled five-piece door: solid core, raised stiles/rails and four recessed panels.
	_add_door_box("DoorCore", Vector3(center_x, 0, 0), Vector3(door_width, door_height, door_thickness * 0.58), inset_material)
	for x in [stile_width * 0.5, door_width - stile_width * 0.5]:
		_add_door_box("VerticalStile", Vector3(x, 0, 0), Vector3(stile_width, door_height, door_thickness), material)
	for y in [-door_height * 0.5 + rail_height * 0.5, 0.0, door_height * 0.5 - rail_height * 0.5]:
		_add_door_box("HorizontalRail", Vector3(center_x, y, 0), Vector3(door_width - stile_width * 2.0, rail_height, door_thickness), material)
	var panel_width := door_width - stile_width * 2.45
	var panel_height := (door_height - rail_height * 3.6) * 0.5
	for y in [-door_height * 0.25, door_height * 0.25]:
		_add_door_box("RecessedPanel", Vector3(center_x, y, door_thickness * 0.34), Vector3(panel_width, panel_height, door_thickness * 0.12), inset_material)

	var shape := BoxShape3D.new()
	shape.size = Vector3(door_width, door_height, door_thickness)
	var collision := CollisionShape3D.new()
	collision.name = "DoorCollision"
	collision.shape = shape
	collision.position = Vector3(center_x, 0.0, 0.0)
	add_child(collision)

	var handle_material := StandardMaterial3D.new()
	handle_material.albedo_color = Color(0.78, 0.62, 0.2, 1.0)
	handle_material.metallic = 0.75
	handle_material.roughness = 0.28
	var handle_mesh := SphereMesh.new()
	handle_mesh.radius = 0.11
	handle_mesh.height = 0.22
	for side in [-1.0, 1.0]:
		var handle := MeshInstance3D.new()
		handle.name = "HandleOutside" if side > 0 else "HandleInside"
		handle.mesh = handle_mesh
		handle.material_override = handle_material
		handle.position = Vector3(door_width - 0.3, 0.0, side * door_thickness * 0.72)
		add_child(handle)
		var lever_mesh := CylinderMesh.new()
		lever_mesh.top_radius = 0.045
		lever_mesh.bottom_radius = 0.045
		lever_mesh.height = 0.42
		lever_mesh.radial_segments = 16
		var lever := MeshInstance3D.new()
		lever.name = "LeverOutside" if side > 0 else "LeverInside"
		lever.mesh = lever_mesh
		lever.material_override = handle_material
		lever.position = Vector3(door_width - 0.48, 0.0, side * door_thickness * 0.82)
		lever.rotation.z = PI * 0.5
		add_child(lever)


func _add_door_box(label: String, box_position: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.subdivide_width = 2
	mesh.subdivide_height = 2
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.position = box_position
	instance.material_override = material
	add_child(instance, true)
