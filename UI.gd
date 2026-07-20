extends Control

@onready var bullets = [$Background/Bullet, $Background/Bullet2, $Background/Bullet3, $Background/Bullet4, $Background/Bullet5, $Background/Bullet6, $Background/Bullet7]
@onready var main = $"../main"

func _process(delta):
	for i in bullets.size():
		bullets[i].visible = i < main.ammo

