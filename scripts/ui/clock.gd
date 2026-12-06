extends Control
class_name Clock123

const frames_to_next_pos = 26

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var tip: TextureRect = $Tip

var next_treshold : int = 0

signal end

func _ready() -> void:
	animated_sprite_2d.frame_changed.connect(check_treshold)
	animated_sprite_2d.global_position=global_position + Vector2(64,64)
	World.clock = self
	go_to_next_timestamp($/root/World/QuestCallbacks.act2_count)


func check_treshold():
	if animated_sprite_2d.frame + 1 ==  next_treshold:
		animated_sprite_2d.speed_scale = 0.0

#To cię Bartku chyba interesuje najbardziej
func go_to_next_timestamp(count: int):
	#tween rotacji wskasówki zegara
	var rotation_tween = create_tween()
	rotation_tween.tween_property(tip, "rotation_degrees", tip.rotation_degrees + (count * 90), 1.0)

	#cień porusza się za wskazówką
	next_treshold += frames_to_next_pos * count
	animated_sprite_2d.show()
	animated_sprite_2d.speed_scale = 2.8 * count
	animated_sprite_2d.play("default")

	#emitujemy koniec czasu
	if next_treshold == 4 * frames_to_next_pos:
		end.emit()



func _on_end() -> void:
	print("chuj")
