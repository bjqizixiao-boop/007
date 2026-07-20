class_name EnemyArchetype
extends Resource

@export var elite := false
@export var view_angle := 80.0
@export var view_distance := 22.0
@export var confirmation_time := 1.5
@export var walk_speed := 2.4
@export var combat_speed := 3.8
@export var reaction_time := 0.55
@export var accuracy := 0.56
@export var cover_reposition_interval := 7.0

static func normal() -> EnemyArchetype:
	return EnemyArchetype.new()

static func elite_guard() -> EnemyArchetype:
	var result := EnemyArchetype.new()
	result.elite = true
	result.view_angle = 95.0
	result.view_distance = 28.0
	result.confirmation_time = 1.0
	result.walk_speed = 2.8
	result.combat_speed = 4.4
	result.reaction_time = 0.3
	result.accuracy = 0.72
	result.cover_reposition_interval = 4.5
	return result

