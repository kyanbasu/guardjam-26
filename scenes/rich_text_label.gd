extends Control

## Speed of typing in characters per second
@export var text_speed = 20
var _total_characters := 0
var _is_typing := false
var _visible_characters_float := 0.0

signal ended_typing

func _ready():
	assert("text" in self, "Node '" + self.name + "' must have a 'text' property to use this script!")
	_total_characters = self.text.length()
	self.visible_characters = 0
	_visible_characters_float = 0.0
	start_typing()

func _process(delta):
	if _is_typing:
		if self.visible_characters < _total_characters:
			_visible_characters_float += text_speed * delta
			self.visible_characters = floori(_visible_characters_float)
		else:
			_is_typing = false
			ended_typing.emit()

func start_typing():
	_total_characters = self.text.length()
	self.visible_characters = 0
	_visible_characters_float = 0.0
	_is_typing = true
