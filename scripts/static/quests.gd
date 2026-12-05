class_name Quests
extends RefCounted

# --- Dialog format reference ---
#
# Node header:
#   [node_id]
#
# Content:
#   Speaker: text                                  Regular line
#   * Choice text -> target_node                    Choice / branch
#   * Choice text -> target_node if_task task_id    Conditional choice
#   !goto node_id                                  Jump immediately (skips the rest of this node)
#   !pause node_id                                 Continue at node_id after this node ends
#   !complete_task task_id                         Complete a task when the node is entered
#   !set_flag flag_name                            Set a quest flag when the node is entered
#   !clear_flag flag_name                          Clear a quest flag when the node is entered
#   !outcome outcome_id                            Set the quest outcome when the node is entered
#
# Task definitions (conditions decide whether the task is part of this branch):
#   @task task_id | Tooltip text
#   @task task_id | Tooltip text | if_flag knows_shortcut
#   @task task_id | Tooltip text | if_not_task found_early
#
# Conditional jumps (evaluated when the node is entered, first match wins):
#   ?if_task task_id -> node_id
#   ?if_not_task task_id -> node_id
#   ?if_outcome outcome_id -> node_id
#   ?if_not_outcome outcome_id -> node_id
#   ?if_flag flag_name -> node_id
#   ?if_not_flag flag_name -> node_id
#   ?if_task task_id if_not_task other_task -> node_id   Multiple conditions must all pass
#   ?else_if_task other_task -> node_id
#   ?else -> node_id
#
# Conditional lines and blocks (if / else-if / else):
#   ?if_task task_id | Speaker: text                Show this line only when the condition passes
#   ?if_task task_id                                Start a conditional block
#   Speaker: text
#   ?else_if_task other_task
#   Speaker: text
#   ?else
#   Speaker: text
#   ?endif                                          End the conditional block
#
# Conditional choices are the conditional-response mechanism. All visible
# choices are listed; use additions or opposed conditions to build if/else sets:
#   * What about the Chef? -> about_chef if_outcome chef_knife:refused
#   * I already found it. -> turn_in if_task find_candy
#
# Supported condition keywords: if_task, if_not_task, if_outcome, if_not_outcome,
# if_flag, if_not_flag.
#
# Cross-quest references: any condition value can be prefixed with another
# quest's id, e.g. if_outcome chef_knife:helped_chef. Without a prefix the
# condition reads the quest that owns the dialog/task.
#   ?if_outcome chef_knife:helped_chef -> special_node
#   @task give_candy | ... | if_outcome chef_knife:helped_chef
#
# --- Quest chaining ---
# Chaining is authored in the scene, not in this file:
#   1. On the NPC that ends the first quest, set post_behavior to
#      Fade Out (FADE_OUT_DESPAWN). Optionally set post_condition so only one
#      result ends the chain, e.g. "if_outcome helped_chef".
#   2. Place a second NPC in the destination room (the same room also works).
#      Give it the next quest_id.
#   3. Set the second NPC's spawn_condition to the first quest's result, e.g.
#      "if_outcome chef_knife:helped_chef" or "if_task chef_knife:return_knife".
# Spawn conditions are live: the NPC fades in/out whenever the condition
# changes, including while the room is already loaded.
#
# --- Task callbacks ---
# Custom scripts can react to quest changes with QuestEventListener nodes (see
# scripts/quest_event_listener.gd) or with the low-level callbacks here:
#   Quests.add_task_callback("generator", "fix_generator", _turn_on_light)
#   Quests.add_outcome_callback("chef_knife", "helped_chef", _on_chef_helped)
#   Quests.add_flag_callback("generator", "power_restored", _on_power_changed)

# --- Data Models ---

class TaskDef:
	var id: String
	var tooltip: String
	var conditions: Array[Dictionary] = []
	func _init(p_id: String, p_tooltip: String) -> void:
		id = p_id
		tooltip = p_tooltip

class ChoiceDef:
	var text: String
	var target_node: String
	var conditions: Array[Dictionary] = []
	func _init(p_text: String, p_target: String) -> void:
		text = p_text
		target_node = p_target

class DialogNode:
	var id: String
	var lines: Array[Dictionary] = []      # [{ "speaker": String, "text": String, "conditions": Array }]
	var choices: Array[ChoiceDef] = []
	var conditions: Array[Dictionary] = [] # [{ "conditions": Array, "target": String }]
	var goto_node: String = ""
	var complete_tasks: Array[String] = []
	var set_flags: Array[String] = []
	var clear_flags: Array[String] = []
	var pause_to_node: String = ""
	var outcome: String = ""

class QuestDef:
	var id: String
	var title: String
	var tasks: Array[TaskDef] = []
	var nodes: Dictionary[String, DialogNode] = {}

static func reset() -> void:
	state.clear()
	for quest_id in definitions:
		_ensure_state(quest_id)
	_notify_ui()

# --- Static Registry & Runtime State ---

static var definitions: Dictionary[String, QuestDef] = {}
static var state: Dictionary[String, Dictionary] = {}
static var on_state_changed: Callable # Optional UI refresh callback
# Extra listeners used by conditional NPCs/items for live quest chaining.
static var state_listeners: Array[Callable] = []

static func load_all(folder_path: String = "res://quests") -> void:
	definitions.clear()
	var dir := DirAccess.open(folder_path)
	if dir == null:
		push_error("Quests folder not found: " + folder_path)
		return

	for file_name in dir.get_files():
		if file_name.ends_with(".txt") or file_name.ends_with(".quest"):
			var quest_id := file_name.get_basename()
			var quest := _parse_file(quest_id, folder_path.path_join(file_name))
			definitions[quest_id] = quest
			_ensure_state(quest_id)

	_notify_ui()

static func _ensure_state(quest_id: String) -> void:
	if not state.has(quest_id):
		state[quest_id] = {
			"started": false,
			"current_node": "start",
			"completed_tasks": {}, # { "task_id": true }
			"flags": {},           # { "flag_name": true }
			"outcome": ""          # Empty until quest finishes
		}
	elif not state[quest_id].has("flags"):
		# Migration for saves created before flags existed.
		state[quest_id]["flags"] = {}

# --- Gameplay API ---

static func get_quest(quest_id: String) -> QuestDef:
	return definitions.get(quest_id)

static func start_or_resume_node(quest_id: String) -> DialogNode:
	_ensure_state(quest_id)
	var quest := get_quest(quest_id)
	if quest == null:
		return null

	var q_state: Dictionary = state[quest_id]
	if not q_state["started"]:
		q_state["started"] = true
		_notify_ui()

	var node_id: String = q_state["current_node"]
	var node: DialogNode = quest.nodes.get(node_id)
	var visited: Dictionary[String, bool] = {}

	while node != null:
		if visited.has(node_id):
			push_warning("Dialog loop detected in quest '%s' at node '%s'." % [quest_id, node_id])
			return null
		visited[node_id] = true

		var next_id := _next_conditional_node(quest_id, node)
		if next_id.is_empty():
			next_id = node.goto_node
		if next_id.is_empty():
			break

		node_id = next_id
		q_state["current_node"] = node_id
		node = quest.nodes.get(node_id)

	if node != null:
		_apply_node_side_effects(quest_id, node)
	return node

static func choose_option(quest_id: String, target_node_id: String) -> DialogNode:
	_ensure_state(quest_id)
	state[quest_id]["current_node"] = target_node_id
	return start_or_resume_node(quest_id)

static func _next_conditional_node(quest_id: String, node: DialogNode) -> String:
	for rule in node.conditions:
		var conditions: Array = rule.get("conditions", [])
		if _conditions_pass(quest_id, conditions):
			return rule.get("target", "")
	return ""

static func _apply_node_side_effects(quest_id: String, node: DialogNode) -> void:
	var q_state: Dictionary = state[quest_id]
	for task_id in node.complete_tasks:
		complete_task(quest_id, task_id)
	for flag_name in node.set_flags:
		set_flag(quest_id, flag_name)
	for flag_name in node.clear_flags:
		clear_flag(quest_id, flag_name)
	if not node.pause_to_node.is_empty():
		q_state["current_node"] = node.pause_to_node
	if not node.outcome.is_empty() and q_state["outcome"] != node.outcome:
		q_state["outcome"] = node.outcome
		_emit_outcome_set(quest_id, node.outcome)
	_notify_ui()

static func complete_task(quest_id: String, task_id: String) -> void:
	_ensure_state(quest_id)
	if state[quest_id]["completed_tasks"].get(task_id, false):
		return
	state[quest_id]["completed_tasks"][task_id] = true
	_emit_task_completed(quest_id, task_id)
	_notify_ui()

static func is_task_done(quest_id: String, task_id: String) -> bool:
	_ensure_state(quest_id)
	return state[quest_id]["completed_tasks"].get(task_id, false)

static func set_flag(quest_id: String, flag_name: String) -> void:
	_ensure_state(quest_id)
	if state[quest_id]["flags"].get(flag_name, false):
		return
	state[quest_id]["flags"][flag_name] = true
	_emit_flag_changed(quest_id, flag_name, true)
	_notify_ui()

static func clear_flag(quest_id: String, flag_name: String) -> void:
	_ensure_state(quest_id)
	if not state[quest_id]["flags"].get(flag_name, false):
		return
	state[quest_id]["flags"].erase(flag_name)
	_emit_flag_changed(quest_id, flag_name, false)
	_notify_ui()

static func has_flag(quest_id: String, flag_name: String) -> bool:
	_ensure_state(quest_id)
	return state[quest_id]["flags"].get(flag_name, false)

static func is_started(quest_id: String) -> bool:
	_ensure_state(quest_id)
	return state[quest_id]["started"]

# A task is visible when its branch conditions pass. Invisible tasks are skipped
# entirely, so a dialog branch can skip or replace checklist entries.
static func is_task_visible(quest_id: String, task_id: String) -> bool:
	var quest := get_quest(quest_id)
	if quest == null:
		return false
	for task in quest.tasks:
		if task.id == task_id:
			return _conditions_pass(quest_id, task.conditions)
	return false

# Tasks unlock in order: a task is available once every *visible* task before it
# is done. Hidden branch tasks do not block progress.
static func is_task_available(quest_id: String, task_id: String) -> bool:
	_ensure_state(quest_id)
	if not state[quest_id]["started"]:
		return false
	var quest := get_quest(quest_id)
	if quest == null:
		return false
	for task in quest.tasks:
		if not is_task_visible(quest_id, task.id):
			continue
		if task.id == task_id:
			return true
		if not is_task_done(quest_id, task.id):
			return false
	return false

static func get_outcome(quest_id: String) -> String:
	_ensure_state(quest_id)
	return state[quest_id]["outcome"]

static func is_active(quest_id: String) -> bool:
	_ensure_state(quest_id)
	var q_state: Dictionary = state[quest_id]
	return q_state["started"] and q_state["outcome"].is_empty()

static func get_checklist(quest_id: String) -> Array[Dictionary]:
	# Returns only the visible tasks unlocked so far:
	# [{ "id": String, "tooltip": String, "done": bool }] for HUD
	var result: Array[Dictionary] = []
	var quest := get_quest(quest_id)
	if quest == null:
		return result
	for task in quest.tasks:
		if not is_task_visible(quest_id, task.id):
			continue
		if not is_task_available(quest_id, task.id):
			break
		result.append({
			"id": task.id,
			"tooltip": task.tooltip,
			"done": is_task_done(quest_id, task.id)
		})
	return result

# --- Conditions ---

static func is_line_visible(quest_id: String, line: Dictionary) -> bool:
	var conditions: Array = line.get("conditions", [])
	return _conditions_pass(quest_id, conditions)

static func is_choice_visible(quest_id: String, choice: ChoiceDef) -> bool:
	return _conditions_pass(quest_id, choice.conditions)

# Used by Interactable.spawn_condition. Text uses the same syntax as quest
# conditions, e.g. "if_outcome chef_knife:helped_chef if_not_task chef_knife:give_knife".
static func conditions_text_pass(scope_quest_id: String, text: String) -> bool:
	var trimmed := text.strip_edges()
	if trimmed.is_empty():
		return true
	if not condition_text_is_valid(trimmed):
		push_warning(
			"Invalid spawn condition '%s'. Use pairs such as 'if_outcome quest:outcome'." % text
		)
		# Fail open so a typo cannot silently make authored content unreachable.
		return true
	return _conditions_pass(scope_quest_id, _parse_condition_tokens(trimmed))

const CONDITION_KINDS := {
	"if_task": true,
	"if_not_task": true,
	"if_outcome": true,
	"if_not_outcome": true,
	"if_flag": true,
	"if_not_flag": true,
}

static func condition_text_is_valid(text: String) -> bool:
	var tokens := text.strip_edges().split(" ", false)
	if tokens.is_empty() or tokens.size() % 2 != 0:
		return false
	var i := 0
	while i + 1 < tokens.size():
		if not CONDITION_KINDS.has(tokens[i].trim_prefix("?")):
			return false
		if tokens[i + 1].strip_edges().is_empty():
			return false
		i += 2
	return true

static func _conditions_pass(quest_id: String, conditions: Array) -> bool:
	for condition: Dictionary in conditions:
		if not _condition_passes(quest_id, condition):
			return false
	return true

static func _condition_passes(quest_id: String, condition: Dictionary) -> bool:
	var type: String = condition.get("type", "")
	var value: String = condition.get("value", "")
	var target_quest: String = condition.get("quest", quest_id)
	match type:
		"task":
			return is_task_done(target_quest, value)
		"not_task":
			return not is_task_done(target_quest, value)
		"outcome":
			return get_outcome(target_quest) == value
		"not_outcome":
			return get_outcome(target_quest) != value
		"flag":
			return has_flag(target_quest, value)
		"not_flag":
			return not has_flag(target_quest, value)
	return false

# --- Save / Load Serialization ---

static func export_save_data() -> Dictionary:
	return state.duplicate(true)

static func import_save_data(saved_state: Dictionary) -> void:
	state = saved_state.duplicate(true)
	for quest_id in definitions:
		_ensure_state(quest_id)
	_notify_ui()

static func _notify_ui() -> void:
	if on_state_changed.is_valid():
		on_state_changed.call()
	if state_listeners.is_empty():
		return
	for listener in state_listeners.duplicate():
		if listener.is_valid():
			listener.call()
		else:
			state_listeners.erase(listener)

static func add_state_listener(listener: Callable) -> void:
	# Static arrays must not hold lambdas: Godot 4.7 crashes at shutdown when a
	# lambda Callable is destroyed during static variable cleanup.
	if listener.get_object() == null:
		push_warning("Quests.add_state_listener needs a bound method, not a lambda.")
		return
	if not state_listeners.has(listener):
		state_listeners.append(listener)

static func remove_state_listener(listener: Callable) -> void:
	state_listeners.erase(listener)

# --- Task / outcome / flag callback registration ---
# These forward to the QuestEvents autoload so lambdas are safe at shutdown.
# See autoloads/quest_events.gd.

static func _quest_events() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("QuestEvents")

static func add_task_listener(listener: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("add_task_listener", listener)

static func remove_task_listener(listener: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("remove_task_listener", listener)

static func add_outcome_listener(listener: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("add_outcome_listener", listener)

static func remove_outcome_listener(listener: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("remove_outcome_listener", listener)

static func add_flag_listener(listener: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("add_flag_listener", listener)

static func remove_flag_listener(listener: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("remove_flag_listener", listener)

static func add_task_callback(target_quest: String, target_task: String, callback: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("add_task_callback", target_quest, target_task, callback)

static func add_outcome_callback(target_quest: String, target_outcome: String, callback: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("add_outcome_callback", target_quest, target_outcome, callback)

static func add_flag_callback(target_quest: String, target_flag: String, callback: Callable) -> void:
	var events := _quest_events()
	if events:
		events.call("add_flag_callback", target_quest, target_flag, callback)

static func _emit_task_completed(quest_id: String, task_id: String) -> void:
	var events := _quest_events()
	if events:
		events.call("emit_task_completed", quest_id, task_id)

static func _emit_outcome_set(quest_id: String, outcome: String) -> void:
	var events := _quest_events()
	if events:
		events.call("emit_outcome_set", quest_id, outcome)

static func _emit_flag_changed(quest_id: String, flag_name: String, value: bool) -> void:
	var events := _quest_events()
	if events:
		events.call("emit_flag_changed", quest_id, flag_name, value)

# --- Plaintext Parser ---

static func _parse_file(quest_id: String, path: String) -> QuestDef:
	var quest := QuestDef.new()
	quest.id = quest_id
	quest.title = quest_id.capitalize()

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open quest file: %s" % path)
		return quest

	var current_node: DialogNode = null
	var condition_stack: Array = []

	while not file.eof_reached():
		var raw_line := file.get_line().strip_edges()
		if raw_line.is_empty() or raw_line.begins_with("#"):
			continue

		if raw_line.begins_with("@title "):
			quest.title = raw_line.trim_prefix("@title ").strip_edges()
		elif raw_line.begins_with("@task "):
			var parts := raw_line.trim_prefix("@task ").split("|", false, 2)
			if parts.size() >= 2:
				var task := TaskDef.new(parts[0].strip_edges(), parts[1].strip_edges())
				if parts.size() == 3:
					task.conditions = _parse_condition_tokens(parts[2])
				quest.tasks.append(task)
		elif raw_line.begins_with("[") and raw_line.ends_with("]"):
			if not condition_stack.is_empty():
				push_warning("Unclosed condition block before node '%s'." % raw_line)
				condition_stack.clear()
			var node_id := raw_line.substr(1, raw_line.length() - 2).strip_edges()
			current_node = DialogNode.new()
			current_node.id = node_id
			quest.nodes[node_id] = current_node
		elif current_node != null:
			_parse_node_line(current_node, raw_line, condition_stack)

	if not condition_stack.is_empty():
		push_warning("Unclosed condition block at end of quest '%s'." % quest_id)

	return quest

static func _parse_node_line(node: DialogNode, raw_line: String, condition_stack: Array) -> void:
	if raw_line == "?endif":
		if condition_stack.is_empty():
			push_warning("Found ?endif without an open condition block.")
		else:
			condition_stack.pop_back()
		return

	# Conditional jump to another node.
	if raw_line.begins_with("?") and "->" in raw_line:
		var flow := raw_line.trim_prefix("?").strip_edges()
		var parts := flow.split("->", false, 1)
		if parts.size() == 2:
			var left := parts[0].strip_edges()
			var target := parts[1].strip_edges()
			var base_conditions := _collect_conditions(condition_stack)
			if left == "else":
				node.conditions.append({
					"conditions": base_conditions,
					"target": target
				})
				return
			var condition_text := left
			if condition_text.begins_with("else_"):
				condition_text = condition_text.trim_prefix("else_")
			var conditions := _parse_condition_tokens(condition_text)
			if conditions.is_empty():
				push_warning("Conditional jump has no valid conditions: %s" % raw_line)
				return
			node.conditions.append({
				"conditions": _combine_conditions(base_conditions, conditions),
				"target": target
			})
		return

	# Single conditional line. else/else_if need a block because they must
	# remember the preceding branch conditions.
	if raw_line.begins_with("?") and "|" in raw_line:
		var flow := raw_line.trim_prefix("?").strip_edges()
		var parts := flow.split("|", false, 1)
		if parts.size() == 2:
			var left := parts[0].strip_edges()
			if left == "else" or left.begins_with("else_if_"):
				push_warning("Use an ?else / ?else_if block for conditional lines: %s" % raw_line)
				return
			var conditions := _parse_condition_tokens(left)
			if conditions.is_empty():
				push_warning("Conditional line has no valid conditions: %s" % raw_line)
				return
			var line := _parse_dialog_line(parts[1].strip_edges())
			if not line.is_empty():
				line["conditions"] = _combine_conditions(_collect_conditions(condition_stack), conditions)
				node.lines.append(line)
		return

	# Start or continue a conditional block.
	if raw_line.begins_with("?"):
		var flow := raw_line.trim_prefix("?").strip_edges()
		if flow == "else":
			_apply_else_branch(condition_stack)
			return

		var is_else_if := flow.begins_with("else_if_")
		var condition_text := flow
		if is_else_if:
			condition_text = flow.trim_prefix("else_")
		var conditions := _parse_condition_tokens(condition_text)
		if conditions.is_empty():
			push_warning("Condition block has no valid conditions: %s" % raw_line)
			return

		if is_else_if:
			_apply_else_if_branch(condition_stack, conditions)
		else:
			condition_stack.append({
				"current": conditions,
				"previous": [],
				"last_raw": conditions
			})
		return

	if raw_line.begins_with("* "):
		var parts := raw_line.trim_prefix("* ").split("->", false, 1)
		if parts.size() == 2:
			var rhs := parts[1].strip_edges()
			var target := rhs.get_slice(" ", 0)
			var inline_conditions := _parse_condition_tokens(rhs.substr(target.length()))
			var choice := ChoiceDef.new(parts[0].strip_edges(), target)
			choice.conditions = _combine_conditions(_collect_conditions(condition_stack), inline_conditions)
			node.choices.append(choice)
		return

	if raw_line.begins_with("!goto "):
		node.goto_node = raw_line.trim_prefix("!goto ").strip_edges()
	elif raw_line.begins_with("!pause "):
		node.pause_to_node = raw_line.trim_prefix("!pause ").strip_edges()
	elif raw_line.begins_with("!complete_task "):
		node.complete_tasks.append(raw_line.trim_prefix("!complete_task ").strip_edges())
	elif raw_line.begins_with("!set_flag "):
		node.set_flags.append(raw_line.trim_prefix("!set_flag ").strip_edges())
	elif raw_line.begins_with("!clear_flag "):
		node.clear_flags.append(raw_line.trim_prefix("!clear_flag ").strip_edges())
	elif raw_line.begins_with("!outcome "):
		node.outcome = raw_line.trim_prefix("!outcome ").strip_edges()
	elif ":" in raw_line:
		var line := _parse_dialog_line(raw_line)
		if not line.is_empty():
			line["conditions"] = _collect_conditions(condition_stack)
			node.lines.append(line)

static func _parse_dialog_line(raw_line: String) -> Dictionary:
	var colon_idx := raw_line.find(":")
	if colon_idx == -1:
		return {}
	return {
		"speaker": raw_line.substr(0, colon_idx).strip_edges(),
		"text": raw_line.substr(colon_idx + 1).strip_edges(),
		"conditions": []
	}

# Parses tokens such as "if_task find_knife if_not_task return_knife".
static func _parse_condition_tokens(text: String) -> Array[Dictionary]:
	var conditions: Array[Dictionary] = []
	var tokens := text.strip_edges().split(" ", false)
	var i := 0
	while i + 1 < tokens.size():
		var kind := tokens[i].trim_prefix("?")
		var value := tokens[i + 1].strip_edges()
		var type := ""
		match kind:
			"if_task":
				type = "task"
			"if_not_task":
				type = "not_task"
			"if_outcome":
				type = "outcome"
			"if_not_outcome":
				type = "not_outcome"
			"if_flag":
				type = "flag"
			"if_not_flag":
				type = "not_flag"

		if type.is_empty():
			i += 1
			continue

		var condition := { "type": type, "value": value }
		# A "quest_id:value" prefix lets a condition reference another quest.
		var sep := value.find(":")
		if sep > 0:
			condition["quest"] = value.substr(0, sep)
			condition["value"] = value.substr(sep + 1)
		conditions.append(condition)
		i += 2
	return conditions

static func _collect_conditions(condition_stack: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for frame in condition_stack:
		var current: Array = frame.get("current", [])
		for condition: Dictionary in current:
			result.append(condition)
	return result

# --- Conditional block branches (if / else-if / else) ---

static func _apply_else_if_branch(condition_stack: Array, conditions: Array[Dictionary]) -> void:
	if condition_stack.is_empty():
		push_warning("Found ?else_if without an open condition block.")
		return
	var frame: Dictionary = condition_stack.back()
	var last_raw: Array = frame.get("last_raw", [])
	if not last_raw.is_empty():
		frame["previous"].append(last_raw)
	frame["last_raw"] = conditions
	var negated := _negate_conditions(_flatten_condition_groups(frame["previous"]))
	frame["current"] = _combine_conditions(negated, conditions)

static func _apply_else_branch(condition_stack: Array) -> void:
	if condition_stack.is_empty():
		push_warning("Found ?else without an open condition block.")
		return
	var frame: Dictionary = condition_stack.back()
	var last_raw: Array = frame.get("last_raw", [])
	if last_raw.is_empty():
		push_warning("Found a second ?else in the same condition block.")
		return
	frame["previous"].append(last_raw)
	frame["last_raw"] = []
	frame["current"] = _negate_conditions(_flatten_condition_groups(frame["previous"]))

static func _flatten_condition_groups(groups: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for group in groups:
		for condition: Dictionary in group:
			result.append(condition)
	return result

static func _negate_conditions(conditions: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for condition in conditions:
		result.append(_negate_condition(condition))
	return result

static func _negate_condition(condition: Dictionary) -> Dictionary:
	var negated := condition.duplicate()
	match negated.get("type", ""):
		"task":
			negated["type"] = "not_task"
		"not_task":
			negated["type"] = "task"
		"outcome":
			negated["type"] = "not_outcome"
		"not_outcome":
			negated["type"] = "outcome"
		"flag":
			negated["type"] = "not_flag"
		"not_flag":
			negated["type"] = "flag"
	return negated

static func _combine_conditions(base: Array[Dictionary], extra: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.append_array(base)
	result.append_array(extra)
	return result
