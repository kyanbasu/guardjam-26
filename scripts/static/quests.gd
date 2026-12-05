class_name Quests
extends RefCounted

# --- Data Models ---

class TaskDef:
	var id: String
	var tooltip: String
	func _init(p_id: String, p_tooltip: String) -> void:
		id = p_id
		tooltip = p_tooltip

class ChoiceDef:
	var text: String
	var target_node: String
	func _init(p_text: String, p_target: String) -> void:
		text = p_text
		target_node = p_target

class DialogNode:
	var id: String
	var lines: Array[Dictionary] = []      # [{ "speaker": String, "text": String }]
	var choices: Array[ChoiceDef] = []
	var conditions: Array[Dictionary] = [] # [{ "task": String, "target": String }]
	var complete_tasks: Array[String] = []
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
			"outcome": ""          # Empty until quest finishes
		}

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

	# Evaluate ?if_task jumps (e.g., player found item while away)
	var visited: Dictionary[String, bool] = {}
	while node != null and not visited.has(node_id):
		visited[node_id] = true
		var next_id := ""
		for cond in node.conditions:
			if is_task_done(quest_id, cond["task"]):
				next_id = cond["target"]
				break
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

static func _apply_node_side_effects(quest_id: String, node: DialogNode) -> void:
	var q_state: Dictionary = state[quest_id]
	for task_id in node.complete_tasks:
		complete_task(quest_id, task_id)
	if not node.pause_to_node.is_empty():
		q_state["current_node"] = node.pause_to_node
	if not node.outcome.is_empty():
		q_state["outcome"] = node.outcome
	_notify_ui()

static func complete_task(quest_id: String, task_id: String) -> void:
	_ensure_state(quest_id)
	state[quest_id]["completed_tasks"][task_id] = true
	_notify_ui()

static func is_task_done(quest_id: String, task_id: String) -> bool:
	_ensure_state(quest_id)
	return state[quest_id]["completed_tasks"].get(task_id, false)

# Tasks unlock in order: a task is available once every task before it is done.
static func is_task_available(quest_id: String, task_id: String) -> bool:
	_ensure_state(quest_id)
	if not state[quest_id]["started"]:
		return false
	var quest := get_quest(quest_id)
	if quest == null:
		return false
	for task in quest.tasks:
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
	# Returns only the tasks unlocked so far:
	# [{ "id": String, "tooltip": String, "done": bool }] for HUD
	var result: Array[Dictionary] = []
	var quest := get_quest(quest_id)
	if quest == null:
		return result
	for task in quest.tasks:
		if not is_task_available(quest_id, task.id):
			break
		result.append({
			"id": task.id,
			"tooltip": task.tooltip,
			"done": is_task_done(quest_id, task.id)
		})
	return result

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

	while not file.eof_reached():
		var raw_line := file.get_line().strip_edges()
		if raw_line.is_empty() or raw_line.begins_with("#"):
			continue

		if raw_line.begins_with("@title "):
			quest.title = raw_line.trim_prefix("@title ").strip_edges()
		elif raw_line.begins_with("@task "):
			var parts := raw_line.trim_prefix("@task ").split("|", false, 1)
			if parts.size() == 2:
				quest.tasks.append(TaskDef.new(parts[0].strip_edges(), parts[1].strip_edges()))
		elif raw_line.begins_with("[") and raw_line.ends_with("]"):
			var node_id := raw_line.substr(1, raw_line.length() - 2).strip_edges()
			current_node = DialogNode.new()
			current_node.id = node_id
			quest.nodes[node_id] = current_node
		elif current_node != null:
			if raw_line.begins_with("* "):
				var parts := raw_line.trim_prefix("* ").split("->", false, 1)
				if parts.size() == 2:
					current_node.choices.append(ChoiceDef.new(parts[0].strip_edges(), parts[1].strip_edges()))
			elif raw_line.begins_with("?if_task "):
				var parts := raw_line.trim_prefix("?if_task ").split("->", false, 1)
				if parts.size() == 2:
					current_node.conditions.append({
						"task": parts[0].strip_edges(),
						"target": parts[1].strip_edges()
					})
			elif raw_line.begins_with("!pause "):
				current_node.pause_to_node = raw_line.trim_prefix("!pause ").strip_edges()
			elif raw_line.begins_with("!complete_task "):
				current_node.complete_tasks.append(raw_line.trim_prefix("!complete_task ").strip_edges())
			elif raw_line.begins_with("!outcome "):
				current_node.outcome = raw_line.trim_prefix("!outcome ").strip_edges()
			elif ":" in raw_line:
				var colon_idx := raw_line.find(":")
				var speaker := raw_line.substr(0, colon_idx).strip_edges()
				var text := raw_line.substr(colon_idx + 1).strip_edges()
				current_node.lines.append({ "speaker": speaker, "text": text })

	return quest