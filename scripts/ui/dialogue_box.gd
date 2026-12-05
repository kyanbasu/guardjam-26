class_name DialogueBox
extends PanelContainer

const HINT_CONTINUE := "E: continue"
const HINT_CHOICES := "Up / Down: choose    Enter: confirm"

@onready var speaker_label: Label = $MarginContainer/VBoxContainer/SpeakerLabel
@onready var text_label: RichTextLabel = $MarginContainer/VBoxContainer/TextLabel
@onready var choices_box: VBoxContainer = $MarginContainer/VBoxContainer/ChoicesBox
@onready var hint_label: Label = $MarginContainer/VBoxContainer/HintLabel

var is_choosing: bool = false

func _ready() -> void:
	add_to_group(&"dialogue_box")
	hide_box()

func show_line(speaker: String, text: String) -> void:
	visible = true
	is_choosing = false
	_clear_choices()

	speaker_label.text = speaker
	speaker_label.visible = not speaker.is_empty()
	text_label.text = text

	hint_label.text = HINT_CONTINUE
	hint_label.visible = true

func show_choices(choices: Array[Quests.ChoiceDef], on_selected: Callable) -> void:
	visible = true
	is_choosing = true
	_clear_choices()

	hint_label.text = HINT_CHOICES
	hint_label.visible = true

	for i in choices.size():
		var choice := choices[i]
		var btn := Button.new()
		btn.text = choice.text
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			is_choosing = false
			_clear_choices()
			on_selected.call(choice.target_node)
		)
		choices_box.add_child(btn)
		if i == 0:
			btn.grab_focus() # Allows arrow keys + Enter/Space selection

func hide_box() -> void:
	is_choosing = false
	_clear_choices()
	visible = false

func _clear_choices() -> void:
	for child in choices_box.get_children():
		choices_box.remove_child(child)
		child.queue_free()
