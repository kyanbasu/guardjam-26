extends Node


const DODATEK_ZIGGY___HARVEST_MOON_WALTZ_CLASSICAL_GUITARS_MP_3 = preload("uid://bxqxuxryrhbtt")
const ZIGGY___HARVEST_MOON_WALTZ_ACOUSTIC_GUITARS_MP_3 = preload("uid://drjuqrewo348l")
const ZIGGY___HARVEST_MOON_WALTZ_BASS_MP_3 = preload("uid://dm4l33aidujfx")
const ZIGGY___HARVEST_MOON_WALTZ_OTHER_INSTRUMENTS_MP_3 = preload("uid://k4jkw2dmrw3u")
var music1 : AudioInstance
var music2 : AudioInstance
var music3 : AudioInstance
var music4 : AudioInstance

func _ready() -> void:
	AudioManager.initialize()
	reset_music()
	music1.finished.connect(reset_music)

func change_music_volume(new_vol : float = 1.0):
	music1.volume_linear = new_vol
	music2.volume_linear = new_vol
	music3.volume_linear = new_vol
	if is_instance_valid(music4):
		music4.volume_linear = new_vol

func stop_music():
	music1.destroy()
	music2.destroy()
	music3.destroy()

func reset_music():
	for audio_chanel in AudioManager.audio_instances:
		for audio_instance in AudioManager.audio_instances[audio_chanel]:
			AudioManager.remove_audio_instance(audio_instance)

	music1 = AudioManager.play(ZIGGY___HARVEST_MOON_WALTZ_ACOUSTIC_GUITARS_MP_3)
	music1.play(18.0)
	music2 = AudioManager.play(ZIGGY___HARVEST_MOON_WALTZ_BASS_MP_3)
	music2.play(18.0)
	music3 = AudioManager.play(ZIGGY___HARVEST_MOON_WALTZ_OTHER_INSTRUMENTS_MP_3)
	music3.play(18.0)
	#music4 = AudioManager.play(DODATEK_ZIGGY___HARVEST_MOON_WALTZ_CLASSICAL_GUITARS_MP_3)
#	music4.play(18.0)

func get_music_timestamp():
	return music1.get_playback_position()
