extends Node2D

@onready var sprite_2d: Sprite2D = $Sprite2D

const PLUS_AGR = preload("res://textures/PlusAGR.png")
const PLUS_GTR = preload("res://textures/PlusGTR.png")
const PLUS_KC = preload("res://textures/PlusKC.png")
const PLUS = preload("res://textures/Plus.png")

func initialize(sprite = PLUS):
	sprite_2d.texture = sprite
	var alpha_tween = create_tween()
	var pos_tween = create_tween()
	var scale_tween = create_tween()

	alpha_tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), 2.0).set_trans(Tween.TRANS_BOUNCE)
	pos_tween.tween_property(self, "global_position", global_position + Vector2(0, -30), 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(self, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BOUNCE)
	await scale_tween.finished
	queue_free()
