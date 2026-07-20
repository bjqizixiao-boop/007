class_name AlertDirector
extends Node

signal stimulus_emitted(event: StimulusEvent)
signal global_alert_changed(active: bool, last_known_position: Vector3)

var global_alert := false
var last_known_position := Vector3.ZERO

func emit_stimulus(event: StimulusEvent) -> void:
	stimulus_emitted.emit(event)

func complete_radio_call(position: Vector3) -> void:
	global_alert = true
	last_known_position = position
	global_alert_changed.emit(true, position)
	emit_stimulus(StimulusEvent.new(StimulusEvent.Kind.SIGHTING, position, 200.0))

func clear_alert() -> void:
	global_alert = false
	global_alert_changed.emit(false, last_known_position)

