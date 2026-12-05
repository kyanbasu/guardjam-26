extends RichTextLabel

## Speed of typing in characters per second
@export var text_speed: int = 20

var _total_characters: int = 0
var _is_typing: bool = false
var _visible_characters_float: float = 0.0

signal ended_typing


func _ready() -> void:
	_total_characters = self.text.length()
	self.visible_characters = 0
	start_typing()


func _process(delta: float) -> void:
	if not _is_typing:
		return

	if self.visible_characters >= _total_characters:
		_is_typing = false
		ended_typing.emit()
		return

	_visible_characters_float += text_speed * delta
	self.visible_characters = floori(_visible_characters_float)


func start_typing() -> void:
	_total_characters = self.text.length()
	self.visible_characters = 0
	_visible_characters_float = 0.0
	_is_typing = true