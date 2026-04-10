extends Node2D

const SPEED = 180.0

func _process(delta):
	var dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_D): dir.x += 1
	if Input.is_key_pressed(KEY_A): dir.x -= 1
	if Input.is_key_pressed(KEY_S): dir.y += 1
	if Input.is_key_pressed(KEY_W): dir.y -= 1
	position += dir.normalized() * SPEED * delta
	position.x = clamp(position.x, 15, 885)
	position.y = clamp(position.y, 15, 585)
