class_name World
extends Node2D

@export var starting_room: String = "main"
@export var starting_door_id: StringName = &"default"

@onready var room_container: Node2D = $RoomContainer
@onready var player: CharacterBody2D = $Player

var selected_door: Door = null
var _is_transitioning: bool = false

@export var tooltip : Label

const ROOMS_DIR := "res://scenes/rooms"

var _room_paths: Dictionary[String, String] = {}

func _ready() -> void:
	add_to_group(&"world")
	_index_rooms(ROOMS_DIR)
	await _load_room(starting_room, starting_door_id)
	if Fader:
		await Fader._fade_in()

func _index_rooms(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("Could not open rooms directory: %s" % dir_path)
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not file_name.begins_with("."):
			var full_path := dir_path.path_join(file_name)
			if dir.current_is_dir():
				_index_rooms(full_path)
			else:
				# Strip .remap so exported builds still find packed .tscn files
				var clean_name := file_name.trim_suffix(".remap")
				if clean_name.ends_with(".tscn"):
					var room_id := clean_name.get_basename()
					if _room_paths.has(room_id):
						push_warning("Duplicate room ID '%s' found at %s" % [room_id, full_path])
					_room_paths[room_id] = dir_path.path_join(clean_name)
		file_name = dir.get_next()
	dir.list_dir_end()

func _unhandled_input(event: InputEvent) -> void:
	if _is_transitioning or selected_door == null:
		return

	var required_action : StringName = selected_door.get_required_action()
	if event.is_action_pressed(required_action):
		get_viewport().set_input_as_handled()
		_change_room(selected_door.target_room, selected_door.door_id)

func _change_room(room_name: String, target_door_id: StringName) -> void:
	if room_name.is_empty() or _is_transitioning:
		return

	_is_transitioning = true
	player.set_physics_process(false)

	if Fader:
		await Fader._fade_out()

	await _load_room(room_name, target_door_id)

	if Fader:
		await Fader._fade_in()

	player.set_physics_process(true)
	_is_transitioning = false

func _load_room(room_id: String, pair_door_id: StringName) -> void:
	selected_door = null

	var scene_path: String = _room_paths.get(room_id, "")
	if scene_path.is_empty():
		push_error("Room ID not found in room map: '%s'" % room_id)
		return

	for child in room_container.get_children():
		child.queue_free()
	# Wait one frame so freed doors leave the "doors" group before searching
	await get_tree().process_frame

	var packed_room := load(scene_path) as PackedScene
	var new_room := packed_room.instantiate()
	room_container.add_child(new_room)

	for door: Door in get_tree().get_nodes_in_group(&"doors"):
		if door.door_id == pair_door_id:
			player.global_position = door.spawn_point.global_position
			player.velocity = Vector2.ZERO
			break

func select_door(door: Door) -> void:
	selected_door = door
	tooltip.text = door.tooltip

func deselect_door(door: Door) -> void:
	if selected_door == door:
		selected_door = null
		tooltip.text = ""
