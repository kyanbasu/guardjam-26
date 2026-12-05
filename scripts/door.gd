class_name Door
extends Area2D

enum DoorType {
	ENTER, # Behind player (z_index = -1), triggered with "up" (W)
	EXIT   # In front of player (z_index = 1), triggered with "down" (S)
}

@export var door_type: DoorType = DoorType.ENTER
@export var door_id: StringName = &"default" # Must match the paired door in target_room
@export var target_room: String = ""         # e.g. "hallway_0" or "cafeteria" (in scenes/rooms/)

@export var texture : Texture = null
@onready var sprite_2d: Sprite2D = $Sprite2D

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D



@onready var spawn_point: Marker2D = $SpawnPoint

var tooltip : String

func _ready() -> void:
	add_to_group(&"doors")
	z_index = -1 if door_type == DoorType.ENTER else 1
	tooltip = "W to enter" if door_type == DoorType.ENTER else "S to exit"
	
	# conecting signals 
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	#changeble door texture
	if texture != null:
		#var old_size = sprite_2d.texture.get_size()
		sprite_2d.texture = texture
		sprite_2d.scale *= 3
	animated_sprite_2d.hide()
	#animated_sprite_2d.play("ENTER")
		
		

func get_required_action() -> StringName:
	return &"up" if door_type == DoorType.ENTER else &"down"

func _on_body_entered(body: Node2D) -> void:
	if body is not Player:
		return
	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		world.select_door(self)
		
	if door_type == DoorType.ENTER:
		animated_sprite_2d.play("ENTER")
	if door_type == DoorType.EXIT:
		animated_sprite_2d.play("EXIT")
	animated_sprite_2d.show()
	var tween = create_tween()
	tween.tween_property(sprite_2d, "modulate:a", 100.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _on_body_exited(body: Node2D) -> void:
	if body is not Player:
		return
	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		world.deselect_door(self)
	animated_sprite_2d.hide()
	var tween = create_tween()
	tween.tween_property(sprite_2d, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	
	
