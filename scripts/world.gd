class_name World
extends Node2D

enum ACTS {
	PROLOGUE,
	ACT1,
	ACT2,
	ACT3
}

@export var current_act : ACTS = ACTS.ACT1

@export var starting_room: String = "main"
@export var starting_door_id: StringName = &"default"
@export var tooltip: Label
@export var dialogue_box: DialogueBox
@export var popup_spawn: Control
@export var popup : PackedScene
@export var item_pool: ItemPool
# Extra pools used by markers with a matching pool_id. Leave empty for the
# original single-pool behavior.
@export var tagged_item_pools: Array[ItemPool] = []

@onready var room_container: Node2D = $RoomContainer
@onready var player: CharacterBody2D = $Player
@onready var camera_2d: Camera2D = $Player/Camera2D

var selected_door: Door = null
var selected_interactable: Interactable = null
var dialogue_owner: Interactable = null
var current_room_id: String = ""

var _is_transitioning: bool = false
var _room_paths: Dictionary[String, String] = {}
# room_id -> Array of { marker_path, marker_key, entry }
var _item_spawn_plan: Dictionary[String, Array] = {}

var next_act_queued
signal after_dialog

static var clock : Clock123

const ROOMS_DIR := "res://scenes/rooms"
const DEFAULT_ITEM_POOL_PATH := "res://resources/item_pool.tres"
const ITEM_SCENE: PackedScene = preload("res://prefabs/item.tscn")
const DRAGON_ROAR = preload("uid://c0c2w356bk4dg")

func _ready() -> void:
	player.visible = false
	add_to_group(&"world")
	
	if dialogue_box == null:
		dialogue_box = get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox

	_index_rooms(ROOMS_DIR)
	Inventory.reset()
	Quests.reset()
	Quests.load_all("res://quests")
	WorldState.reset()
	_plan_item_spawns()
	_update_tooltip()

	current_room_id = starting_room
	if Fader:
		await Fader._fade_in(1)
	
	current_act = ACTS.ACT1
	await _load_room(current_room_id, starting_door_id)

	cutscene()
	current_act = ACTS.PROLOGUE
	await get_tree().create_timer(2.7).timeout
	await _next_act(false)
	player.start_quick_time_event()

func cutscene():
	player.set_physics_process(false)
	camera_2d.global_position.x = -1500.0
	await get_tree().create_timer(0.1 if OS.has_feature("editor") else 2.0).timeout
	player.visible = true
	var camera_pan_tween = create_tween()
	camera_pan_tween.tween_property(camera_2d, "global_position", Vector2(player.global_position.x, camera_2d.global_position.y), 0.3 if OS.has_feature("editor") else 3.0)\
	.set_trans(Tween.TRANS_CUBIC)\
	.set_ease(Tween.EASE_OUT)
	
	AudioManager.play(DRAGON_ROAR)
	await camera_pan_tween.finished
	player.set_physics_process(true)

func on_dialogue_end() -> void:
	after_dialog.emit()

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
	if _is_transitioning:
		return

	# All input during a conversation goes to the interactable that owns it.
	if is_instance_valid(dialogue_owner):
		if dialogue_box != null and dialogue_box.is_choosing:
			return
		if event.is_action_pressed(dialogue_owner.get_required_action()):
			get_viewport().set_input_as_handled()
			dialogue_owner.interact()
			_update_tooltip()
		return
	dialogue_owner = null

	if is_dialogue_open():
		return

	if selected_interactable != null:
		var required_action := selected_interactable.get_required_action()
		if event.is_action_pressed(required_action):
			get_viewport().set_input_as_handled()
			if selected_interactable is InteractItem:
				var popup_inst = popup.instantiate()
				popup_spawn.add_child(popup_inst)
				if selected_interactable.item_type == InteractItem.ItemType.QUEST:
					popup_inst.start("Podniesiono %s" % selected_interactable.quest_item_name)
				else:
					popup_inst.start("Podniesiono %d %s" % [selected_interactable.item_amount, InteractItem.item_tr[selected_interactable.item_type]])
			selected_interactable.interact()
			_update_tooltip()
			return

	if selected_door != null:
		var required_action := selected_door.get_required_action()
		if event.is_action_pressed(required_action):
			get_viewport().set_input_as_handled()
			_change_room(selected_door.target_room, selected_door.door_id)

func begin_dialogue(owner: Interactable) -> void:
	dialogue_owner = owner
	_update_tooltip()

func end_dialogue() -> void:
	dialogue_owner = null
	_update_tooltip()

func is_dialogue_open() -> bool:
	return is_instance_valid(dialogue_owner) or (dialogue_box != null and dialogue_box.visible)

func _change_room(room_name: String, target_door_id: StringName) -> void:
	if room_name.is_empty() or _is_transitioning:
		return
	if not _room_paths.has(room_name):
		push_error("Room ID not found in room map: '%s'" % room_name)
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
	selected_interactable = null
	dialogue_owner = null
	_update_tooltip()

	var scene_path: String = _room_paths.get(room_id, "")
	if scene_path.is_empty():
		push_error("Room ID not found in room map: '%s'" % room_id)
		return

	for child in room_container.get_children():
		child.queue_free()
	# Wait one frame so freed doors leave the "doors" group before searching
	await get_tree().process_frame

	current_room_id = room_id
	var packed_room := load(scene_path) as PackedScene
	if packed_room == null:
		push_error("Could not load room scene: '%s'" % scene_path)
		return

	var new_room := packed_room.instantiate()
	room_container.add_child(new_room)

	for i in range(len(ACTS)):
		var act_node = new_room.get_node_or_null("act%s" % (i))
		if act_node:
			if current_act != i:
				new_room.remove_child(act_node)
			else:
				act_node.visible = true

	_spawn_room_items(new_room, room_id)

	for door: Door in get_tree().get_nodes_in_group(&"doors"):
		if door.door_id == pair_door_id:
			player.global_position = door.spawn_point.global_position
			player.velocity = Vector2.ZERO
			break

func select_door(door: Door) -> void:
	selected_door = door
	_update_tooltip()

func deselect_door(door: Door) -> void:
	if selected_door == door:
		selected_door = null
		_update_tooltip()

func select_interactable(intr: Interactable) -> void:
	if is_dialogue_open():
		return
	selected_interactable = intr
	_update_tooltip()

func deselect_interactable(intr: Interactable) -> void:
	if selected_interactable == intr:
		selected_interactable = null
		_update_tooltip()

func _update_tooltip() -> void:
	if tooltip == null:
		return

	if is_dialogue_open():
		tooltip.text = ""
	elif selected_interactable != null:
		tooltip.text = "[E] %s" % selected_interactable.tooltip
	elif selected_door != null:
		tooltip.text = selected_door.tooltip
	else:
		tooltip.text = ""

# --- Item pool spawning ---

func _plan_item_spawns() -> void:
	_item_spawn_plan.clear()

	var pools := _get_item_pools()
	if pools.is_empty():
		return

	var markers: Array[Dictionary] = []
	for room_id in _room_paths.keys():
		var packed_room := load(_room_paths[room_id]) as PackedScene
		if packed_room == null:
			continue

		# Instantiate off-tree only to inspect the authored markers.
		var room_root := packed_room.instantiate()
		_collect_item_spawn_markers(room_root, room_root, room_id, markers)
		room_root.free()

	if markers.is_empty():
		if _pools_have_entries(pools):
			push_warning("Item pools have entries, but no enabled ItemSpawnMarker nodes were found.")
		return

	var missing_pool_ids: Dictionary[StringName, bool] = {}
	for marker_data in markers:
		var marker_pool_id: StringName = marker_data["pool_id"]
		if not pools.has(marker_pool_id):
			missing_pool_ids[marker_pool_id] = true
	for missing_id in missing_pool_ids:
		push_warning("Item spawn markers use pool id '%s', but no such pool is configured." % missing_id)

	var rng := RandomNumberGenerator.new()
	rng.seed = WorldState.run_seed

	for pool_id in pools:
		var pool: ItemPool = pools[pool_id]
		var desired_items := _expand_pool_entries(pool)
		if desired_items.is_empty():
			continue

		var pool_markers: Array[Dictionary] = []
		for marker_data in markers:
			if marker_data["pool_id"] == pool_id:
				pool_markers.append(marker_data)

		if pool_markers.is_empty():
			push_warning("Item pool '%s' has entries, but no markers use that pool id." % pool_id)
			continue

		var placed_count := mini(desired_items.size(), pool_markers.size())
		if desired_items.size() > pool_markers.size():
			push_warning(
				"Item pool '%s' requests %d items but only %d markers exist. %d items will not be placed."
				% [pool_id, desired_items.size(), pool_markers.size(), desired_items.size() - pool_markers.size()]
			)

		_shuffle_markers(pool_markers, rng)

		for i in range(placed_count):
			var marker_data: Dictionary = pool_markers[i]
			var room_id: String = marker_data["room_id"]
			if not _item_spawn_plan.has(room_id):
				_item_spawn_plan[room_id] = []
			var room_plan: Array = _item_spawn_plan[room_id]
			room_plan.append({
				"marker_path": marker_data["marker_path"],
				"marker_key": marker_data["marker_key"],
				"entry": desired_items[i],
			})

func _get_item_pools() -> Dictionary[StringName, ItemPool]:
	var pools: Dictionary[StringName, ItemPool] = {}

	var default_pool := item_pool
	if default_pool == null:
		default_pool = load(DEFAULT_ITEM_POOL_PATH) as ItemPool
	if default_pool != null:
		pools[&"default"] = default_pool

	for pool in tagged_item_pools:
		if pool == null:
			continue

		var pool_id := pool.pool_id
		if pool_id.is_empty() or pool_id == &"default":
			push_warning("Tagged item pool '%s' needs a unique pool_id; skipping." % pool.resource_path)
			continue
		if pools.has(pool_id):
			push_warning("Duplicate item pool id '%s'; skipping the later pool." % pool_id)
			continue
		pools[pool_id] = pool

	return pools

func _expand_pool_entries(pool: ItemPool) -> Array[ItemPoolEntry]:
	var result: Array[ItemPoolEntry] = []
	for entry in pool.entries:
		if entry == null:
			continue
		for _i in range(maxi(1, entry.spawn_count)):
			result.append(entry)
	return result

func _pools_have_entries(pools: Dictionary[StringName, ItemPool]) -> bool:
	for pool in pools.values():
		if pool != null and not pool.entries.is_empty():
			return true
	return false

func _collect_item_spawn_markers(
	node: Node,
	room_root: Node,
	room_id: String,
	out: Array[Dictionary]
) -> void:
	if node is ItemSpawnMarker:
		var marker := node as ItemSpawnMarker
		if marker.enabled:
			var marker_path := room_root.get_path_to(marker)
			out.append({
				"room_id": room_id,
				"marker_path": marker_path,
				"marker_key": marker.get_marker_key(marker_path),
				"pool_id": marker.get_pool_id(),
			})

	for child in node.get_children():
		_collect_item_spawn_markers(child, room_root, room_id, out)

func _shuffle_markers(markers: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	for i in range(markers.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swapped := markers[i]
		markers[i] = markers[j]
		markers[j] = swapped

func _spawn_room_items(room_root: Node, room_id: String) -> void:
	if not _item_spawn_plan.has(room_id):
		return

	for marker_data in _item_spawn_plan[room_id]:
		var data: Dictionary = marker_data
		var marker_path: NodePath = data["marker_path"]
		var marker := room_root.get_node_or_null(marker_path) as ItemSpawnMarker
		if marker == null:
			push_warning("Item spawn marker missing in room '%s': %s" % [room_id, marker_path])
			continue

		var entry: ItemPoolEntry = data["entry"]
		_spawn_pooled_item(marker, entry, room_id, data["marker_key"])

func _spawn_pooled_item(
	marker: ItemSpawnMarker,
	entry: ItemPoolEntry,
	room_id: String,
	marker_key: String
) -> void:
	if entry == null:
		return

	var item := ITEM_SCENE.instantiate() as InteractItem
	if item == null:
		push_error("Could not instantiate item scene: %s" % ITEM_SCENE.resource_path)
		return

	# Stable for the whole run so consuming the item works when a room reloads.
	item.custom_id = "item_spawn:%s:%s" % [room_id, marker_key]
	entry.apply_to(item)
	entry.add_visual(item)

	var parent := marker.get_parent()
	item.position = marker.position
	parent.add_child(item)

func _next_act(load_scene: bool = true) -> void:
	if _is_transitioning:
		return

	_is_transitioning = true
	player.set_physics_process(false)

	if Fader:
		await Fader._fade_out("AKT %s" % (current_act + 1), 0 if OS.has_feature("editor") else 2)

	current_act += 1

	$Canvas/Clock.visible = false

	if current_act == ACTS.ACT2:
		if Quests.get_outcome("act1_choosing_safe_place") == "kafeteria":
			await _load_room("hallway_0", "0_basement")
		else:
			await _load_room("basement", "0_basement")
			
		var qst = load("res://prefabs/act2_start_quest.tscn").instantiate()
		player.add_child(qst)
		
		$Canvas/Clock.visible = true


	if current_act == ACTS.ACT3:
		if (Quests.get_outcome("agregator_act1_self") != "" and Quests.get_outcome("act2_old_man_happy_agregat_done") != "accepted" ) or Quests.get_outcome("act2_agregat_self") != "":
			_toggle_light(false)
	
	if load_scene:
		print("%s %s" % [current_room_id, current_act])
		await _load_room(current_room_id, "")

	if Fader:
		await Fader._fade_in()

	_is_transitioning = false

	if current_act == ACTS.ACT2:
		return

	player.set_physics_process(true)

func _end_screen(msg: String) -> void:
	_is_transitioning = true
	player.set_physics_process(false)

	if Fader:
		await Fader._fade_out(msg)
	
	await get_tree().create_timer(2).timeout

	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _toggle_light(enabled: bool) -> void:
	player._toggle_light(!enabled)
	$CanvasModulate.visible = !enabled
