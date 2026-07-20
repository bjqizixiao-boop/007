class_name StimulusEvent
extends RefCounted

enum Kind { FOOTSTEP, GUNSHOT, IMPACT, BODY_FALL, SIGHTING, BODY_FOUND }

var kind := Kind.FOOTSTEP
var position := Vector3.ZERO
var radius := 0.0
var source: Node

func _init(p_kind := Kind.FOOTSTEP, p_position := Vector3.ZERO, p_radius := 0.0, p_source: Node = null) -> void:
	kind = p_kind
	position = p_position
	radius = p_radius
	source = p_source

