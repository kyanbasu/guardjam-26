class_name Player
extends CharacterBody2D

signal enter
signal exit


@export var speed = 400
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

@export var light : Node2D

func get_input():
	var input_direction = Input.get_axis("left", "right")
	
	velocity.x = input_direction * speed
	if(input_direction == 0):
		animated_sprite_2d.play("Idle")
	else:
		animated_sprite_2d.play("Walk")
		var tween = get_tree().create_tween()
		tween.tween_property(light, "scale:x", input_direction, 0.1)
		animated_sprite_2d.flip_h = true if input_direction < 0 else false

func _physics_process(_delta):
	get_input()
	move_and_slide()
