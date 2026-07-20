extends Node

@onready var animplayer = $"../CharacterBody3D/Camera3D/pistol/animplayer"

const FIRE_ANIMATION := "attachment_vm_pi_papa320_mag_skeleton|fire1"
const RELOAD_ANIMATION := "attachment_vm_pi_papa320_mag_skeleton|reload_empty"
const DRAW_ANIMATION := "attachment_vm_pi_papa320_mag_skeleton|draw_first"
const DRAW_EMPTY_ANIMATION := "attachment_vm_pi_papa320_mag_skeleton|draw_empty"
const IDLE_ANIMATION := "attachment_vm_pi_papa320_mag_skeleton|idle"
const ADS_ANIMATION := "ads"

@onready var firesound = $"../CharacterBody3D/firesound"
@onready var dryFireSound = $"../CharacterBody3D/dryFireSound"
@onready var aimcast = $"../CharacterBody3D/Camera3D/RayCast3D"
@onready var nuke_animplayer = $"../AnimationPlayer"

var ammo := 7
var damage := 50
var target
var shots := 0
var ads := false
var reload_finished := true
var inspecting := false
var is_nuke := false
var reload_amount := 0

func _input(event):
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func nuke():
	if ads:
		animplayer.play_backwards(ADS_ANIMATION)
	is_nuke = true
	nuke_animplayer.play("tablet")

func shoot():
	if is_nuke or not reload_finished or inspecting:
		return
	if ammo != 0:
		animplayer.stop()
		animplayer.play(FIRE_ANIMATION)
		firesound.playing = true
		shots += 1
		ammo -= 1
		if aimcast.is_colliding():
			target = aimcast.get_collider()
			if target.is_in_group("enemy"):
				target.health -= damage
	if ammo == 0:
		dryFireSound.playing = true

func reload():
	if is_nuke or inspecting or ammo == 7 or not reload_finished:
		return
	animplayer.play(RELOAD_ANIMATION)
	reload_amount = 7 if ammo == 0 else shots
	shots = 0

func idle():
	if is_nuke or animplayer.is_playing():
		return
	animplayer.play(IDLE_ANIMATION)

func draw():
	if is_nuke or ads or not reload_finished:
		return
	animplayer.stop()
	animplayer.play(DRAW_EMPTY_ANIMATION if ammo == 0 else DRAW_ANIMATION)

func ads_func():
	if is_nuke or inspecting or not reload_finished:
		return
	ads = not ads
	if ads:
		animplayer.play(ADS_ANIMATION)
	else:
		animplayer.play_backwards(ADS_ANIMATION)

func _on_animplayer_animation_finished(anim_name):
	if anim_name == RELOAD_ANIMATION:
		ammo = mini(ammo + reload_amount, 7)
		reload_amount = 0
		reload_finished = true
	elif anim_name == DRAW_ANIMATION or anim_name == DRAW_EMPTY_ANIMATION:
		inspecting = false

func _on_animplayer_animation_started(anim_name):
	if anim_name == RELOAD_ANIMATION:
		reload_finished = false
	elif anim_name == DRAW_ANIMATION or anim_name == DRAW_EMPTY_ANIMATION:
		inspecting = true
