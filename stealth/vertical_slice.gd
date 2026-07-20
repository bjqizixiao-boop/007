extends Node3D

const GUARD_LAYOUT := [
	["Lobby / Reception", Vector3(0, 0.2, -28), false, [Vector3(-12, 0.2, -28), Vector3(12, 0.2, -28)]],
	["Kitchen / Dining", Vector3(34, 0.2, -13), false, [Vector3(28, 0.2, -13), Vector3(42, 0.2, -13)]],
	["Office / Family", Vector3(-34, 0.2, 13), false, [Vector3(-42, 0.2, 13), Vector3(-27, 0.2, 13)]],
	["Second Floor West", Vector3(-18, 3.2, -12), false, [Vector3(-18, 3.2, -36), Vector3(-18, 3.2, 12)]],
	["Second Floor East", Vector3(18, 3.2, 12), true, [Vector3(18, 3.2, -12), Vector3(18, 3.2, 36)]],
	["Stairs / Roof", Vector3(0, 6.2, -30), true, [Vector3(-14, 6.2, -30), Vector3(14, 6.2, -30)]],
]

var director: AlertDirector
var alert_label: Label

func _ready() -> void:
	director = AlertDirector.new()
	director.name = "AlertDirector"
	director.add_to_group("alert_director")
	add_child(director)
	_spawn_player()
	_spawn_guards()
	_spawn_cover_points()
	_build_hud()
	director.global_alert_changed.connect(_on_alert_changed)

func _spawn_player() -> void:
	var player := ThirdPersonPlayer.new()
	player.name = "OriginalAgent"
	player.position = Vector3(0, 0.3, 42)
	add_child(player)

func _spawn_guards() -> void:
	for index in GUARD_LAYOUT.size():
		var data: Array = GUARD_LAYOUT[index]
		var guard := GuardAI.new()
		guard.name = "EliteGuard%d" % (index + 1) if data[2] else "Guard%d" % (index + 1)
		guard.guard_label = data[0] + (" [ELITE]" if data[2] else "")
		guard.position = data[1]
		guard.archetype = EnemyArchetype.elite_guard() if data[2] else EnemyArchetype.normal()
		for point in data[3]:
			guard.patrol_points.append(point)
		add_child(guard)

func _spawn_cover_points() -> void:
	var positions := [Vector3(-8, 0.2, 11), Vector3(8, 0.2, 11), Vector3(-20, 0.2, -28), Vector3(20, 0.2, -28), Vector3(-5, 3.2, -10), Vector3(5, 3.2, 10)]
	for index in positions.size():
		var cover := CoverPoint3D.new()
		cover.name = "CoverPoint%02d" % (index + 1)
		cover.position = positions[index]
		cover.height_type = CoverPoint3D.HeightType.LOW if index < 2 else CoverPoint3D.HeightType.HIGH
		cover.peek_direction = Vector3.RIGHT if index % 2 == 0 else Vector3.LEFT
		add_child(cover)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.015, 0.025, 0.04, 0.82)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(430, 116)
	layer.add_child(panel)
	var title := Label.new()
	title.position = Vector2(32, 28)
	title.text = "ORIGINAL INFILTRATION // MANSION SLICE"
	title.add_theme_font_size_override("font_size", 18)
	layer.add_child(title)
	var controls := Label.new()
	controls.position = Vector2(32, 57)
	controls.text = "WASD Move   Space Jump   Shift Sprint   C Crouch   RMB Aim\nLMB Fire   V Shoulder   Q Cover   F Takedown"
	controls.modulate = Color(0.72, 0.82, 0.9)
	layer.add_child(controls)
	alert_label = Label.new()
	alert_label.position = Vector2(32, 104)
	alert_label.text = "ALERT: CLEAR"
	alert_label.modulate = Color(0.45, 0.95, 0.65)
	layer.add_child(alert_label)
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-5, -14)
	crosshair.add_theme_font_size_override("font_size", 22)
	layer.add_child(crosshair)

func _on_alert_changed(active: bool, _position: Vector3) -> void:
	alert_label.text = "ALERT: GLOBAL" if active else "ALERT: CLEAR"
	alert_label.modulate = Color(1.0, 0.25, 0.18) if active else Color(0.45, 0.95, 0.65)
