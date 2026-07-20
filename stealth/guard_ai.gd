class_name GuardAI
extends CharacterBody3D

enum State { PATROL, SUSPICIOUS, INVESTIGATE, SEARCH, COMBAT, RETURN, UNCONSCIOUS, DEAD }

@export var archetype := EnemyArchetype.normal()
@export var patrol_points: Array[Vector3] = []
@export var guard_label := "Guard"

var state := State.PATROL
var suspicion := 0.0
var patrol_index := 0
var search_remaining := 0.0
var radio_remaining := -1.0
var radio_completed := false
var last_known_position := Vector3.ZERO
var origin_position := Vector3.ZERO
var zone_hits := {DamageEvent.HitZone.HEAD: 0, DamageEvent.HitZone.TORSO: 0, DamageEvent.HitZone.LIMB: 0}
var director: AlertDirector
var player: Node3D
var status_label: Label3D

func _ready() -> void:
	add_to_group("guards")
	origin_position = global_position
	director = get_tree().get_first_node_in_group("alert_director") as AlertDirector
	player = get_tree().get_first_node_in_group("player") as Node3D
	_build_guard()
	if director:
		director.stimulus_emitted.connect(_on_stimulus)
		director.global_alert_changed.connect(_on_global_alert)

func _physics_process(delta: float) -> void:
	if state in [State.UNCONSCIOUS, State.DEAD]:
		return
	_perceive_player(delta)
	if radio_remaining >= 0.0:
		radio_remaining -= delta
		if radio_remaining <= 0.0 and not radio_completed:
			radio_completed = true
			director.complete_radio_call(last_known_position)
	match state:
		State.PATROL: _patrol(delta)
		State.SUSPICIOUS: _face(last_known_position)
		State.INVESTIGATE: _move_toward(last_known_position, archetype.walk_speed, delta)
		State.SEARCH: _search(delta)
		State.COMBAT: _combat(delta)
		State.RETURN: _return_to_post(delta)
	status_label.text = "%s\n%s  %d%%" % [guard_label, State.keys()[state], int(suspicion * 100.0)]

func _perceive_player(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var to_player := player.global_position + Vector3.UP - (global_position + Vector3.UP * 1.55)
	var distance := to_player.length()
	var forward := -global_basis.z
	var angle := rad_to_deg(forward.angle_to(to_player.normalized()))
	var visible := distance <= archetype.view_distance and angle <= archetype.view_angle * 0.5 and _has_clear_sight(player.global_position + Vector3.UP * 0.9)
	if visible:
		var crouch_factor := 0.52 if player.get("crouched") == true else 1.0
		var distance_factor := clampf(1.2 - distance / archetype.view_distance, 0.25, 1.0)
		var movement_factor := clampf(player.velocity.length() / 5.0, 0.45, 1.35)
		suspicion = minf(1.0, suspicion + delta / archetype.confirmation_time * crouch_factor * distance_factor * movement_factor)
		last_known_position = player.global_position
		if suspicion >= 1.0 and state != State.COMBAT:
			_enter_combat()
		elif suspicion > 0.15 and state == State.PATROL:
			set_state(State.SUSPICIOUS)
	else:
		suspicion = maxf(suspicion - delta * (0.08 if suspicion > 0.5 else 0.18), 0.0)
		if state == State.SUSPICIOUS and suspicion <= 0.05:
			set_state(State.INVESTIGATE)

func _has_clear_sight(target: Vector3) -> bool:
	# Head and chest probes prevent thin foreground objects from creating false certainty.
	for eye_height: float in [1.6, 1.2]:
		var start: Vector3 = global_position + Vector3.UP * eye_height
		var query := PhysicsRayQueryParameters3D.create(start, target)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit and (hit.collider == player or (hit.collider is Node and hit.collider.is_ancestor_of(player))):
			return true
	return false

func _enter_combat() -> void:
	set_state(State.COMBAT)
	if is_instance_valid(player):
		last_known_position = player.global_position
	# Local shout is immediate; the shared alert waits for the interruptible radio call.
	if director:
		director.emit_stimulus(StimulusEvent.new(StimulusEvent.Kind.SIGHTING, global_position, 14.0, self))
	radio_remaining = 1.25
	radio_completed = false

func _combat(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if _has_clear_sight(player.global_position + Vector3.UP):
		last_known_position = player.global_position
		_face(player.global_position)
	else:
		search_remaining = 20.0
		set_state(State.SEARCH)

func _search(delta: float) -> void:
	search_remaining -= delta
	_move_toward(last_known_position, archetype.walk_speed, delta)
	if search_remaining <= 0.0:
		set_state(State.RETURN)
		suspicion = 0.45

func _patrol(delta: float) -> void:
	if patrol_points.is_empty():
		return
	var target := patrol_points[patrol_index]
	_move_toward(target, archetype.walk_speed, delta)
	if global_position.distance_to(target) < 0.8:
		patrol_index = (patrol_index + 1) % patrol_points.size()

func _return_to_post(delta: float) -> void:
	_move_toward(origin_position, archetype.walk_speed, delta)
	if global_position.distance_to(origin_position) < 0.8:
		set_state(State.PATROL)

func _move_toward(target: Vector3, speed: float, delta: float) -> void:
	var direction := target - global_position
	direction.y = 0.0
	if direction.length() > 0.15:
		direction = direction.normalized()
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		_face(target)
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 4.0 * delta)
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	move_and_slide()

func _face(target: Vector3) -> void:
	var flat := target
	flat.y = global_position.y
	if global_position.distance_squared_to(flat) > 0.02:
		look_at(flat, Vector3.UP, true)

func _on_stimulus(event: StimulusEvent) -> void:
	if state in [State.UNCONSCIOUS, State.DEAD] or event.source == self:
		return
	if global_position.distance_to(event.position) > event.radius:
		return
	last_known_position = event.position
	if event.kind in [StimulusEvent.Kind.GUNSHOT, StimulusEvent.Kind.SIGHTING, StimulusEvent.Kind.BODY_FOUND]:
		suspicion = maxf(suspicion, 0.8)
		set_state(State.INVESTIGATE if event.kind != StimulusEvent.Kind.SIGHTING else State.COMBAT)
	else:
		suspicion = maxf(suspicion, 0.3)
		set_state(State.INVESTIGATE)

func _on_global_alert(active: bool, position: Vector3) -> void:
	if active and state not in [State.UNCONSCIOUS, State.DEAD]:
		last_known_position = position
		suspicion = 1.0
		set_state(State.COMBAT)

func receive_damage(event: DamageEvent) -> void:
	if state in [State.UNCONSCIOUS, State.DEAD]:
		return
	var interrupted_radio := radio_remaining >= 0.0
	radio_remaining = -1.0 # Any hit interrupts the 1.25 second radio action.
	if event.hit_zone == DamageEvent.HitZone.TORSO and event.impact_position != Vector3.ZERO:
		var local_height := to_local(event.impact_position).y
		if local_height > 1.45:
			event.hit_zone = DamageEvent.HitZone.HEAD
		elif local_height < 0.65:
			event.hit_zone = DamageEvent.HitZone.LIMB
	zone_hits[event.hit_zone] += 1
	var threshold := 1 if event.hit_zone == DamageEvent.HitZone.HEAD else (2 if event.hit_zone == DamageEvent.HitZone.TORSO else 4)
	if zone_hits[event.hit_zone] >= threshold:
		_become_body(State.UNCONSCIOUS if event.non_lethal else State.DEAD)
	else:
		last_known_position = event.impact_position
		if interrupted_radio:
			set_state(State.COMBAT)
		else:
			_enter_combat()

func can_be_takedown(actor: Node3D) -> bool:
	if state in [State.COMBAT, State.SEARCH, State.UNCONSCIOUS, State.DEAD]:
		return false
	var to_actor := (actor.global_position - global_position).normalized()
	return (-global_basis.z).dot(to_actor) < -0.45

func non_lethal_takedown(actor: Node) -> void:
	_become_body(State.UNCONSCIOUS)
	if director:
		director.emit_stimulus(StimulusEvent.new(StimulusEvent.Kind.BODY_FALL, global_position, 6.0, actor))

func _become_body(result: State) -> void:
	set_state(result)
	velocity = Vector3.ZERO
	rotation.x = PI * 0.5
	position.y = 0.42
	status_label.text = "UNCONSCIOUS" if result == State.UNCONSCIOUS else "DEAD"
	status_label.modulate = Color(0.6, 0.8, 1.0) if result == State.UNCONSCIOUS else Color(1.0, 0.35, 0.3)
	if director:
		director.emit_stimulus(StimulusEvent.new(StimulusEvent.Kind.BODY_FOUND, global_position, 8.0, self))

func set_state(next: State) -> void:
	state = next

func _build_guard() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.8
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.12, 0.16) if archetype.elite else Color(0.18, 0.22, 0.28)
	material.metallic = 0.15 if archetype.elite else 0.0
	material.roughness = 0.62
	mesh.material = material
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = 0.9
	add_child(body)
	status_label = Label3D.new()
	status_label.position = Vector3(0, 2.2, 0)
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status_label.font_size = 32
	status_label.outline_size = 8
	add_child(status_label)
