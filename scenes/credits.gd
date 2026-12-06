extends Control

const TYPING = preload("uid://dpf2dwh8uswna")
const DODATEK_ZIGGY___HARVEST_MOON_WALTZ_CLASSICAL_GUITARS_MP_3 = preload("uid://bxqxuxryrhbtt")
@onready var rich_text_label_5: RichTextLabel = $VBoxContainer/RichTextLabel5

func _ready() -> void:
	rich_text_label_5._is_typing=false
	var sound = AudioManager.play(TYPING)
	Music.stop_music()
	
	await sound.finished
	AudioManager.play(DODATEK_ZIGGY___HARVEST_MOON_WALTZ_CLASSICAL_GUITARS_MP_3)
	rich_text_label_5._is_typing=true
	rich_text_label_5.show()
	canQuit=true
	
var canQuit: bool = false
func _process(_delta) -> void:
	if Input.is_action_just_pressed("escape") and canQuit:
		get_tree().quit()
		
