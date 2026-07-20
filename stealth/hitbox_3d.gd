class_name Hitbox3D
extends Area3D

@export var hit_zone := DamageEvent.HitZone.TORSO
@export var owner_actor: Node

func receive_hit(event: DamageEvent) -> void:
	if is_instance_valid(owner_actor) and owner_actor.has_method("receive_damage"):
		event.hit_zone = hit_zone
		owner_actor.receive_damage(event)

