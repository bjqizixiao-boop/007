extends Control

const NUKE_ANIM := "nuke"

func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == NUKE_ANIM:
		get_tree().quit()
