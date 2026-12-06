class_name DialogueBox
extends PanelContainer

const HINT_CONTINUE := "[E lub klik] Kontynuuj"
const HINT_CHOICES := "[Góra / Dół lub W / S]: wybierz    [Enter / E / klik]: akceptuj"

@onready var speaker_label: Label = $MarginContainer/VBoxContainer/SpeakerLabel
@onready var text_label: RichTextLabel = $MarginContainer/VBoxContainer/TextLabel
@onready var continue_row: HBoxContainer = $MarginContainer/VBoxContainer/Control/ContinueRow
@onready var continue_button: Button = $MarginContainer/VBoxContainer/Control/ContinueRow/ContinueButton
@onready var choices_box: VBoxContainer = $MarginContainer/VBoxContainer/ChoicesBox
@onready var hint_label: Label = $MarginContainer/VBoxContainer/Control/HintLabel

var is_choosing: bool = false

var _continue_callback: Callable = Callable()

func _ready() -> void:
	add_to_group(&"dialogue_box")
	continue_button.pressed.connect(_on_continue_pressed)
	_bind_ui_key(&"ui_up", KEY_W)
	_bind_ui_key(&"ui_down", KEY_S)
	hide_box()

func show_line(speaker: String, text: String, on_continue: Callable = Callable()) -> void:
	visible = true
	is_choosing = false
	_clear_choices()

	_continue_callback = on_continue
	continue_row.visible = on_continue.is_valid()

	speaker_label.text = speaker
	speaker_label.add_theme_color_override("font_color", Color(0.175, 0.119, 0.132, 1.0))
	speaker_label.add_theme_font_size_override("font_size", 24)
	speaker_label.visible = not speaker.is_empty()
	text_label.text = text
	text_label.add_theme_color_override("font_color", Color(0.29, 0.223, 0.171, 1.0))
	text_label.start_typing()

	hint_label.text = HINT_CONTINUE
	hint_label.add_theme_color_override("font_color", Color(0.29, 0.223, 0.171, 1.0))
	hint_label.visible = true

	if continue_row.visible:
		continue_button.grab_focus()

func show_choices(choices: Array[Quests.ChoiceDef], on_selected: Callable) -> void:
	visible = true
	is_choosing = true
	_continue_callback = Callable()
	continue_row.visible = false
	_clear_choices()

	hint_label.text = HINT_CHOICES
	hint_label.add_theme_color_override("font_color", Color(0.29, 0.223, 0.171, 1.0))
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
			btn.grab_focus() # Allows arrow keys, W/S + Enter/Space selection

func hide_box() -> void:
	is_choosing = false
	_continue_callback = Callable()
	continue_row.visible = false
	_clear_choices()
	visible = false

func _on_continue_pressed() -> void:
	if _continue_callback.is_valid():
		_continue_callback.call()

func _unhandled_input(event: InputEvent) -> void:
	# Let the use key (E) confirm the focused choice, like Enter does.
	if not visible or not is_choosing:
		return
	if not event.is_action_pressed(&"use"):
		return

	var focused := get_viewport().gui_get_focus_owner()
	var target: Button = null
	if focused is Button and choices_box.is_ancestor_of(focused):
		target = focused
	elif choices_box.get_child_count() > 0:
		target = choices_box.get_child(0) as Button

	if target == null:
		return
	get_viewport().set_input_as_handled()
	target.pressed.emit()

func _clear_choices() -> void:
	for child in choices_box.get_children():
		choices_box.remove_child(child)
		child.queue_free()

# Keep the engine's UI navigation working with WASD as well as the arrow keys.
func _bind_ui_key(action: StringName, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
