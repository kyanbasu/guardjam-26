extends Node2D

const DROPLETS = preload("uid://hqbkq5hf4sgm")

var sound : AudioInstance = AudioManager.play(DROPLETS, "SFX", 0.5, randf_range(0.9, 1.1))

func _ready() -> void:
	sound.finished.connect(func(): AudioManager.play(DROPLETS, "SFX", 0.5, randf_range(0.9, 1.1)))
