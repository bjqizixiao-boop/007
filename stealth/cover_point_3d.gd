class_name CoverPoint3D
extends Marker3D

enum HeightType { LOW, HIGH }

@export var height_type := HeightType.HIGH
@export var peek_direction := Vector3.RIGHT
var reserved_by: Node

func reserve(actor: Node) -> bool:
	if is_instance_valid(reserved_by) and reserved_by != actor:
		return false
	reserved_by = actor
	return true

func release(actor: Node) -> void:
	if reserved_by == actor:
		reserved_by = null

func is_available() -> bool:
	return not is_instance_valid(reserved_by)

