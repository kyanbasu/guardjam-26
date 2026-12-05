class_name Interactable
extends Area2D

@export var tooltip: String = "Interact"

# Optional stable ID. When empty, a room-relative path is generated at runtime.
@export var custom_id: String = ""

var _uid: String = ""

func _ready() -> void:
	_uid = _build_uid()
	if WorldState.is_consumed(_uid):
		visible = false
		queue_free()
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_on_ready()

func _on_ready() -> void:
	pass

func interact() -> void:
	pass

func get_required_action() -> StringName:
	return &"use"

# Permanently removes this object from the world until the next run.
func consume() -> void:
	WorldState.mark_consumed(_uid)
	disable_interaction()
	queue_free()

# Stops all future interaction without freeing the node.
func disable_interaction() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 0

	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		world.deselect_interactable(self)

func _build_uid() -> String:
	if not custom_id.is_empty():
		return custom_id

	var world := get_tree().get_first_node_in_group(&"world") as World
	if world and world.room_container.get_child_count() > 0:
		var room_root := world.room_container.get_child(0)
		return "%s:%s" % [world.current_room_id, room_root.get_path_to(self)]

	return str(get_path())

func _on_body_entered(body: Node2D) -> void:
	if body is not Player:
		return
	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		world.select_interactable(self)

func _on_body_exited(body: Node2D) -> void:
	if body is not Player:
		return
	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		world.deselect_interactable(self)
