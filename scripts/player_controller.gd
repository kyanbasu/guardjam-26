class_name Player
extends CharacterBody2D

signal enter
signal exit

const FOOTSTEP_STONE = preload("uid://n04nuv7l767l")
const HEART_BEAT = preload("uid://cro8fwbqc77us")


@export var speed = 400
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var quick_hint: AnimatedSprite2D = $AnimatedSprite2D2

@export var spotlight : Node2D
@export var light : Node2D

@onready var line_2d: Line2D = $Line2D
@onready var heart: Sprite2D = $Sprite2D2
@onready var label: Label = $Label


@onready var camera_2d: Camera2D = $Camera2D
var quick_time_event = false
var is_left = false
var quick_time_end_condition = 100
var quick_time_increment = 4
var quick_speed_dicrement = 10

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
	if Input.is_action_just_pressed("debug"):
		start_quick_time_event()
	get_input()
	if velocity.x != 0:
		step_sound_timer -= _delta
	else:
		step_sound_timer = step_interval
	if step_sound_timer <= 0:
		AudioManager.play(FOOTSTEP_STONE, "SFX", 1.0, randf_range(0.9, 1.1))
		step_sound_timer = step_interval
	
	move_and_slide()
	
	
func _process(_delta):
	if quick_time_event:
		var new_scale = ((sin(Time.get_ticks_msec() / 100) + 2) * 0.1) + 1
		label.scale = Vector2(new_scale, new_scale)
		heart.scale = Vector2(new_scale, new_scale)
		if is_left and Input.is_action_just_pressed("left"):
			is_left = false
			print(quick_time_end_condition)
			line_2d.set_point_position(1, Vector2(line_2d.get_point_position(1) + Vector2(quick_time_increment, 0)))
		elif !is_left and Input.is_action_just_pressed("right"):
			is_left = true
			line_2d.set_point_position(1, Vector2(line_2d.get_point_position(1) + Vector2(quick_time_increment, 0)))
			pass
		if quick_time_end_condition <= line_2d.points[1].x:
			stop_quick_time_event()
		line_2d.set_point_position(1, Vector2(line_2d.get_point_position(1)\
		 + Vector2(- _delta * quick_speed_dicrement, 0.0)))
		if line_2d.get_point_position(1).x < 0:
			line_2d.set_point_position(1, Vector2(0,0))

func start_quick_time_event():
	if get_parent().after_dialog.is_connected(start_quick_time_event):
		get_parent().after_dialog.disconnect(start_quick_time_event)
	var heart_beat : AudioInstance = AudioManager.play(HEART_BEAT)
	heart_beat.interpolate_volume(0.0, 4.0) 
	Music.change_music_volume(0.2)
	self.set_physics_process(false)
	print("start qte")
	quick_time_event = true
	label.show()
	quick_hint.show()
	line_2d.show()
	heart.show()
	line_2d.set_point_position(1, Vector2(50,0))
	var tween = create_tween()
	tween.tween_property(camera_2d, "zoom", Vector2(2.0, 2.0), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	
func stop_quick_time_event():
	Music.change_music_volume(1.0)
	print("stop qte")
	line_2d.hide()
	quick_hint.hide()
	heart.hide()
	label.hide()
	var tween = create_tween()
	tween.tween_property(camera_2d, "zoom", Vector2(1.0, 1.0), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	set_physics_process(true)
	quick_time_event = false
	
func _toggle_light(enabled: bool) -> void:
	spotlight.visible = enabled
	light.visible = enabled
