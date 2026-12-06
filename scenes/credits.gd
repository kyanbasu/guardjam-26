extends Control

const TYPING = preload("uid://dpf2dwh8uswna")
const DODATEK_ZIGGY___HARVEST_MOON_WALTZ_CLASSICAL_GUITARS_MP_3 = preload("uid://bxqxuxryrhbtt")

func _ready() -> void:
	var sound = AudioManager.play(TYPING)
	Music.stop_music()
	
	await sound.finished
	AudioManager.play(DODATEK_ZIGGY___HARVEST_MOON_WALTZ_CLASSICAL_GUITARS_MP_3)
