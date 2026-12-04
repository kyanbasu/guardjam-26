class_name Door
extends Area2D

enum DoorType {
	ENTER, # Behind player (z_index = -1), triggered with "up" (W)
	EXIT   # In front of player (z_index = 1), triggered with "down" (S)
}

@export var door_type: DoorType = DoorType.ENTER
@export var door_id: StringName = &"default" # Must match the paired door in target_room
@export var target_room: String = ""         # e.g. "hallway_0" or "cafeteria" (in scenes/rooms/)

@onready var spawn_point: Marker2D = $SpawnPoint

var tooltip : String

func _ready() -> void:
	add_to_group(&"doors")
	z_index = -1 if door_type == DoorType.ENTER else 1
	tooltip = "W to enter" if door_type == DoorType.ENTER else "S to exit to"
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func get_required_action() -> StringName:
	return &"up" if door_type == DoorType.ENTER else &"down"

func _on_body_entered(body: Node2D) -> void:
	if body is not Player:
		return
	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		world.select_door(self)

func _on_body_exited(body: Node2D) -> void:
	if body is not Player:
		return
	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		world.deselect_door(self)
