extends Node

const ZIGGY___HARVEST_MOON_WALTZ_ACOUSTIC_GUITARS_MP_3 = preload("uid://drjuqrewo348l")
const ZIGGY___HARVEST_MOON_WALTZ_BASS_MP_3 = preload("uid://dm4l33aidujfx")
const ZIGGY___HARVEST_MOON_WALTZ_OTHER_INSTRUMENTS_MP_3 = preload("uid://k4jkw2dmrw3u")
var music : AudioInstance

func _ready() -> void:
	AudioManager.initialize()
	reset_music()

func reset_music():
	for audio_chanel in AudioManager.audio_instances:
		for audio_instance in AudioManager.audio_instances[audio_chanel]:
			AudioManager.remove_audio_instance(audio_instance)

	var music = AudioManager.play(ZIGGY___HARVEST_MOON_WALTZ_ACOUSTIC_GUITARS_MP_3)
	AudioManager.play(ZIGGY___HARVEST_MOON_WALTZ_BASS_MP_3)
	AudioManager.play(ZIGGY___HARVEST_MOON_WALTZ_OTHER_INSTRUMENTS_MP_3)
