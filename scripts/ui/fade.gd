extends CanvasLayer

@onready var color_rect : ColorRect = $Fade

@export var label : RichTextLabel

func _ready() -> void:
	color_rect.modulate.a = 0

func _fade_out(type_text: String = "", additional_time : float = 0.0) -> void:
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(color_rect, "modulate:a", 1.0, 0.3)
	label.text = type_text
	label.start_typing()
	await tween.finished
	if additional_time > 0.4:
		await get_tree().create_timer(additional_time).timeout
	

func _fade_in(time: float = 0.3) -> void:
	var tween: Tween = get_tree().create_tween()
	tween.tween_property(color_rect, "modulate:a", 0.0, time)
	await tween.finished
