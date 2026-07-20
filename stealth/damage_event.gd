class_name DamageEvent
extends RefCounted

enum HitZone { HEAD, TORSO, LIMB }

var source: Node
var hit_zone := HitZone.TORSO
var damage := 1.0
var non_lethal := false
var impact_position := Vector3.ZERO

func _init(p_source: Node = null, p_zone := HitZone.TORSO, p_damage := 1.0, p_non_lethal := false, p_position := Vector3.ZERO) -> void:
	source = p_source
	hit_zone = p_zone
	damage = p_damage
	non_lethal = p_non_lethal
	impact_position = p_position

func is_lethal() -> bool:
	return not non_lethal

