extends Node

var failures: Array[String] = []

func _ready() -> void:
	_test_archetypes()
	_test_cover_reservation()
	_test_damage_zones()
	_test_radio_interrupt()
	if failures.is_empty():
		print("STEALTH ACCEPTANCE: 12 checks passed")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_archetypes() -> void:
	var normal := EnemyArchetype.normal()
	var elite := EnemyArchetype.elite_guard()
	_check(normal.view_angle == 80.0 and normal.view_distance == 22.0, "Normal perception tuning")
	_check(normal.confirmation_time == 1.5, "Normal confirmation time")
	_check(elite.view_angle == 95.0 and elite.view_distance == 28.0, "Elite perception tuning")
	_check(elite.confirmation_time == 1.0 and elite.accuracy > normal.accuracy, "Elite response tuning")

func _test_cover_reservation() -> void:
	var cover := CoverPoint3D.new()
	var first := Node.new()
	var second := Node.new()
	add_child(cover)
	add_child(first)
	add_child(second)
	_check(cover.reserve(first), "First cover reservation")
	_check(not cover.reserve(second), "Exclusive cover reservation")
	cover.release(first)
	_check(cover.reserve(second), "Released cover can be reserved")

func _test_damage_zones() -> void:
	var head_guard := GuardAI.new()
	add_child(head_guard)
	head_guard.receive_damage(DamageEvent.new(self, DamageEvent.HitZone.HEAD, 1.0))
	_check(head_guard.state == GuardAI.State.DEAD, "Head is one hit")
	var torso_guard := GuardAI.new()
	add_child(torso_guard)
	torso_guard.receive_damage(DamageEvent.new(self, DamageEvent.HitZone.TORSO, 1.0))
	_check(torso_guard.state != GuardAI.State.DEAD, "Torso survives one hit")
	torso_guard.receive_damage(DamageEvent.new(self, DamageEvent.HitZone.TORSO, 1.0))
	_check(torso_guard.state == GuardAI.State.DEAD, "Torso is two hits")
	var limb_guard := GuardAI.new()
	add_child(limb_guard)
	for hit in 4:
		limb_guard.receive_damage(DamageEvent.new(self, DamageEvent.HitZone.LIMB, 1.0))
		if hit < 3:
			_check(limb_guard.state != GuardAI.State.DEAD, "Limb survives hit %d" % (hit + 1))
	_check(limb_guard.state == GuardAI.State.DEAD, "Limb is four hits")

func _test_radio_interrupt() -> void:
	var guard := GuardAI.new()
	add_child(guard)
	guard.radio_remaining = 1.25
	guard.receive_damage(DamageEvent.new(self, DamageEvent.HitZone.TORSO, 1.0))
	_check(guard.radio_remaining < 0.0, "Damage interrupts radio")

