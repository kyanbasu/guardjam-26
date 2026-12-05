class_name QuestEventListener
extends Node

# Attach this node to a scene and it will react to quest changes. Two ways to
# use it:
#
#   1. Connect the signals below in the editor:
#        task_completed(quest_id, task_id)
#        outcome_set(quest_id, outcome)
#        flag_changed(quest_id, flag_name, value)
#
#   2. Attach a script that extends QuestEventListener and overrides the
#      callbacks, then do anything you like:
#
#        extends QuestEventListener
#
#        func _on_task_completed(quest_id, task_id):
#            if quest_id == "generator" and task_id == "fix_generator":
#                %Light.visible = true
#
# Filters below decide which events reach the signals/callbacks. Leave a filter
# empty to accept any value. Set replay_on_ready to also fire for events that
# already happened in the current run, so state survives room reloads.

signal task_completed(quest_id: String, task_id: String)
signal outcome_set(quest_id: String, outcome: String)
signal flag_changed(quest_id: String, flag_name: String, value: bool)

@export_group("Event Filters")
## Quest to listen to. Empty accepts every quest.
@export var quest_id: String = ""
## Task to react to. Empty accepts any task in the filtered quest.
@export var task_id: String = ""
## Outcome to react to. Empty accepts any outcome in the filtered quest.
@export var outcome_id: String = ""
## Flag to react to. Empty disables flag reactions.
@export var flag_name: String = ""
@export_group("Replay")
## Fire matching callbacks on ready for events already present in the state.
## Replay needs quest_id; empty quest_id skips replay.
@export var replay_on_ready: bool = true

func _ready() -> void:
	Quests.add_task_listener(_handle_task)
	Quests.add_outcome_listener(_handle_outcome)
	Quests.add_flag_listener(_handle_flag)
	if replay_on_ready:
		call_deferred("_replay")

func _exit_tree() -> void:
	Quests.remove_task_listener(_handle_task)
	Quests.remove_outcome_listener(_handle_outcome)
	Quests.remove_flag_listener(_handle_flag)

# --- Signals and overridable callbacks ---

func _on_task_completed(_quest_id: String, _task_id: String) -> void:
	pass

func _on_outcome_set(_quest_id: String, _outcome: String) -> void:
	pass

func _on_flag_changed(_quest_id: String, _flag_name: String, _value: bool) -> void:
	pass

func _handle_task(q: String, t: String) -> void:
	if not _matches(q, t, quest_id, task_id):
		return
	task_completed.emit(q, t)
	_on_task_completed(q, t)

func _handle_outcome(q: String, o: String) -> void:
	if not _matches(q, o, quest_id, outcome_id):
		return
	outcome_set.emit(q, o)
	_on_outcome_set(q, o)

func _handle_flag(q: String, f: String, value: bool) -> void:
	if flag_name.is_empty() or f != flag_name:
		return
	if not quest_id.is_empty() and q != quest_id:
		return
	flag_changed.emit(q, f, value)
	_on_flag_changed(q, f, value)

static func _matches(actual_quest: String, actual_id: String, expected_quest: String, expected_id: String) -> bool:
	if not expected_quest.is_empty() and actual_quest != expected_quest:
		return false
	if not expected_id.is_empty() and actual_id != expected_id:
		return false
	return true

func _replay() -> void:
	if quest_id.is_empty():
		return

	var quest := Quests.get_quest(quest_id)
	if quest != null:
		for task in quest.tasks:
			if not task_id.is_empty() and task.id != task_id:
				continue
			if Quests.is_task_done(quest_id, task.id):
				_handle_task(quest_id, task.id)

	var outcome := Quests.get_outcome(quest_id)
	if not outcome.is_empty():
		_handle_outcome(quest_id, outcome)

	if not flag_name.is_empty() and Quests.has_flag(quest_id, flag_name):
		_handle_flag(quest_id, flag_name, true)
