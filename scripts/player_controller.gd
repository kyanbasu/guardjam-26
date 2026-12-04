class_name Player
extends CharacterBody2D

@export var speed = 400

func get_input():
	var input_direction = Input.get_axis("left", "right")
	velocity.x = input_direction * speed

func _physics_process(_delta):
	get_input()
	move_and_slide()
