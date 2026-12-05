extends Node2D

@onready var sprite_2d: Sprite2D = $Sprite2D

func _ready() -> void:
	#sprite_2d.texture =

	var alpha_tween = create_tween()
	var pos_tween = create_tween()
	var scale_tween = create_tween()

	alpha_tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), 2.0).set_trans(Tween.TRANS_BOUNCE)
	pos_tween.tween_property(self, "global_position", global_position + Vector2(0, -30), 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(self, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BOUNCE)
	
