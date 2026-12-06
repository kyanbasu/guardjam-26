class_name Player
extends CharacterBody2D

signal enter
signal exit

const FOOTSTEP_STONE = preload("uid://n04nuv7l767l")

@export var speed = 400
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

@export var spotlight : Node2D
@export var light : Node2D

func get_input():
	var input_direction = Input.get_axis("left", "right")
	
	velocity.x = input_direction * speed
	if(input_direction == 0):
		animated_sprite_2d.play("Idle")
	else:
		animated_sprite_2d.play("WalkLatarka")
		var tween = get_tree().create_tween()
		tween.tween_property(spotlight, "scale:x", input_direction, 0.1)
		animated_sprite_2d.flip_h = true if input_direction < 0 else false

var step_sound_timer : float = 0.0
var step_interval : float = 0.35
func _physics_process(_delta):
	get_input()
	if velocity.x != 0:
		step_sound_timer -= _delta
	else:
		step_sound_timer = step_interval
	if step_sound_timer <= 0:
		AudioManager.play(FOOTSTEP_STONE, "SFX", 1.0, randf_range(0.9, 1.1))
		step_sound_timer = step_interval

	move_and_slide()

func _toggle_light(enabled: bool) -> void:
	spotlight.visible = enabled
	light.visible = enabled
