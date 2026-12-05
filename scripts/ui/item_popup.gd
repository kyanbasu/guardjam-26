extends Label

func start(_text: String) -> void:
	text = _text
	var tween = get_tree().create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", -200, 3.0)
	tween.tween_property(self, "modulate:a", 0.0, 2.0)
	tween.chain().tween_callback(queue_free)