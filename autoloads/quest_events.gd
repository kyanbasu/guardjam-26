extends Node

# Central quest event bus. Quests calls into this autoload when a task,
# outcome, or flag changes. It lives on a node instead of in a static class
# because Godot 4.7 crashes at shutdown when lambda Callables are stored in
# static variables.
#
# Register receivers with add_*_listener (raw) or add_*_callback (filtered).
# Each callback receives:
#   task    -> (quest_id, task_id)
#   outcome -> (quest_id, outcome_id)
#   flag    -> (quest_id, flag_name, value)
#
# Subscriptions are stored as { callable, quest, task } dictionaries. Invalid
# callables (for example a node freed by a room change) are pruned on the next
# dispatch, so room scripts do not have to unregister if they cannot.

var task_listeners: Array[Dictionary] = []
var outcome_listeners: Array[Dictionary] = []
var flag_listeners: Array[Dictionary] = []

func add_task_listener(listener: Callable) -> void:
	_add_listener(task_listeners, listener, "", "")

func remove_task_listener(listener: Callable) -> void:
	_remove_listener(task_listeners, listener)

func add_outcome_listener(listener: Callable) -> void:
	_add_listener(outcome_listeners, listener, "", "")

func remove_outcome_listener(listener: Callable) -> void:
	_remove_listener(outcome_listeners, listener)

func add_flag_listener(listener: Callable) -> void:
	_add_listener(flag_listeners, listener, "", "")

func remove_flag_listener(listener: Callable) -> void:
	_remove_listener(flag_listeners, listener)

func add_task_callback(target_quest: String, target_task: String, callback: Callable) -> void:
	_add_listener(task_listeners, callback, target_quest, target_task)

func add_outcome_callback(target_quest: String, target_outcome: String, callback: Callable) -> void:
	_add_listener(outcome_listeners, callback, target_quest, target_outcome)

func add_flag_callback(target_quest: String, target_flag: String, callback: Callable) -> void:
	_add_listener(flag_listeners, callback, target_quest, target_flag)

# --- Emitters called by Quests ---

func emit_task_completed(quest_id: String, task_id: String) -> void:
	if task_listeners.is_empty():
		return
	for sub in task_listeners.duplicate():
		var callback: Callable = sub["callable"]
		if not callback.is_valid():
			task_listeners.erase(sub)
			continue
		if not sub["quest"].is_empty() and sub["quest"] != quest_id:
			continue
		if not sub["task"].is_empty() and sub["task"] != task_id:
			continue
		callback.call(quest_id, task_id)

func emit_outcome_set(quest_id: String, outcome: String) -> void:
	if outcome_listeners.is_empty():
		return
	for sub in outcome_listeners.duplicate():
		var callback: Callable = sub["callable"]
		if not callback.is_valid():
			outcome_listeners.erase(sub)
			continue
		if not sub["quest"].is_empty() and sub["quest"] != quest_id:
			continue
		if not sub["task"].is_empty() and sub["task"] != outcome:
			continue
		callback.call(quest_id, outcome)

func emit_flag_changed(quest_id: String, flag_name: String, value: bool) -> void:
	if flag_listeners.is_empty():
		return
	for sub in flag_listeners.duplicate():
		var callback: Callable = sub["callable"]
		if not callback.is_valid():
			flag_listeners.erase(sub)
			continue
		if not sub["quest"].is_empty() and sub["quest"] != quest_id:
			continue
		if not sub["task"].is_empty() and sub["task"] != flag_name:
			continue
		callback.call(quest_id, flag_name, value)

# --- Subscription storage ---

func _add_listener(storage: Array[Dictionary], listener: Callable, filter_a: String, filter_b: String) -> void:
	if not listener.is_valid():
		return
	for sub in storage:
		if sub["callable"] == listener and sub["quest"] == filter_a and sub["task"] == filter_b:
			return
	storage.append({ "callable": listener, "quest": filter_a, "task": filter_b })

func _remove_listener(storage: Array[Dictionary], listener: Callable) -> void:
	for sub in storage.duplicate():
		if sub["callable"] == listener:
			storage.erase(sub)
