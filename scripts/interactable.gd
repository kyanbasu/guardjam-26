class_name Interactable
extends Area2D

@export var tooltip: String = "Interakcja"

# Optional stable ID. When empty, a room-relative path is generated at runtime.
@export var custom_id: String = ""

@export_group("Quest Chain")
## Optional conditions using the same syntax as quest files. The object is only
## shown while every condition passes, e.g. "if_outcome chef_knife:helped_chef"
## or "if_task chef_knife:return_knife". Use "quest_id:value" to reference
## another quest. Leave empty to always show the object.
@export_multiline var spawn_condition: String = ""
## Seconds spent fading in/out when the spawn condition changes. 0 snaps.
@export_range(0.0, 5.0, 0.05, "suffix:s") var spawn_fade_time: float = 0.4

var _uid: String = ""
var _spawn_active: bool = true
var _spawn_tween: Tween = null
var _base_modulate: Color = Color.WHITE
var _interaction_disabled_forever: bool = false
var _initial_monitoring: bool = true
var _initial_monitorable: bool = true
var _initial_collision_layer: int = 1
var _initial_collision_mask: int = 1

func _ready() -> void:
	_base_modulate = modulate
	_capture_interaction_state()
	_uid = _build_uid()
	if WorldState.is_consumed(_uid):
		visible = false
		queue_free()
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_setup_conditional_spawn()
	_on_ready()

func _exit_tree() -> void:
	if not spawn_condition.strip_edges().is_empty():
		Quests.remove_state_listener(_on_quest_state_changed)

func _on_ready() -> void:
	pass

func interact() -> void:
	pass

func get_required_action() -> StringName:
	return &"use"

# The quest that unqualified conditions in spawn_condition belong to.
func _get_condition_scope() -> String:
	return ""

func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	var trimmed := spawn_condition.strip_edges()
	if not trimmed.is_empty() and not Quests.condition_text_is_valid(trimmed):
		warnings.append(
			"spawn_condition is invalid. Use pairs such as 'if_outcome quest:outcome'."
		)
	return warnings

# Permanently removes this object from the world until the next run.
func consume() -> void:
	WorldState.mark_consumed(_uid)
	disable_interaction()
	queue_free()

# Stops interaction. permanent=true is used after a quest resolves; temporary
# hiding (spawn conditions) passes false so the object can return later.
func disable_interaction(permanent: bool = true) -> void:
	if permanent:
		_interaction_disabled_forever = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	collision_layer = 0
	collision_mask = 0

	var world := get_tree().get_first_node_in_group(&"world") as World
	if world:
		world.deselect_interactable(self)

func enable_interaction() -> void:
	if _interaction_disabled_forever:
		return
	monitoring = _initial_monitoring
	monitorable = _initial_monitorable
	collision_layer = _initial_collision_layer
	collision_mask = _initial_collision_mask

func _capture_interaction_state() -> void:
	_initial_monitoring = monitoring
	_initial_monitorable = monitorable
	_initial_collision_layer = collision_layer
	_initial_collision_mask = collision_mask

# --- Conditional spawning (quest chaining) ---

func _setup_conditional_spawn() -> void:
	if spawn_condition.strip_edges().is_empty():
		_spawn_active = true
		return

	Quests.add_state_listener(_on_quest_state_changed)
	var active := _spawn_condition_passes()
	# Force a transition from the opposite state so the first show can fade in.
	_spawn_active = not active
	_apply_spawn_state(active, active and spawn_fade_time > 0.0)

func _spawn_condition_passes() -> bool:
	return Quests.conditions_text_pass(_get_condition_scope(), spawn_condition)

func _on_quest_state_changed() -> void:
	if spawn_condition.strip_edges().is_empty():
		return
	var active := _spawn_condition_passes()
	if active != _spawn_active:
		_apply_spawn_state(active, true)

func _apply_spawn_state(active: bool, animate: bool) -> void:
	_spawn_active = active
	if _spawn_tween != null and _spawn_tween.is_valid():
		_spawn_tween.kill()
	_spawn_tween = null

	if active:
		visible = true
		enable_interaction()
		if animate and spawn_fade_time > 0.0 and is_inside_tree():
			modulate.a = 0.0
			_spawn_tween = create_tween()
			_spawn_tween.tween_property(self, "modulate:a", _base_modulate.a, spawn_fade_time)
		else:
			modulate = _base_modulate
	else:
		disable_interaction(false)
		if animate and spawn_fade_time > 0.0 and is_inside_tree():
			_spawn_tween = create_tween()
			_spawn_tween.tween_property(self, "modulate:a", 0.0, spawn_fade_time)
			_spawn_tween.tween_callback(_finish_spawn_hide)
		else:
			_finish_spawn_hide()

func _finish_spawn_hide() -> void:
	visible = false
	modulate = _base_modulate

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
