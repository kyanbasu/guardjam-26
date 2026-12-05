extends CanvasLayer

@onready var color_rect : ColorRect = $Fade

func _ready() -> void:
	color_rect.modulate.a = 0

func _fade_out() -> void:
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(color_rect, "modulate:a", 1.0, 0.3)
	await tween.finished

func _fade_in() -> void:
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(color_rect, "modulate:a", 0.0, 0.3)
	await tween.finished
