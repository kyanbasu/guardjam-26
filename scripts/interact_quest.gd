class_name InteractQuest
extends Interactable

enum PostQuestBehavior {
	POST_DIALOGUE,    # Keep chatting after the quest resolves
	DISABLE_INTERACT, # Stay visible, but stop accepting interaction
	DESPAWN           # Leave the room for good
}

@export var quest_id: String = ""
@export var post_behavior: PostQuestBehavior = PostQuestBehavior.DISABLE_INTERACT
@export var fallback_post_line: String = "Thanks again for your help."


var _current_node: Quests.DialogNode = null
var _line_index: int = 0
var _in_dialogue: bool = false

func _on_ready() -> void:
	if not Quests.get_outcome(quest_id).is_empty():
		_apply_post_quest_state()

func interact() -> void:
	if quest_id.is_empty():
		push_warning("InteractQuest '%s' has no quest_id." % name)
		return

	if _in_dialogue:
		_advance_line()
		return

	var outcome := Quests.get_outcome(quest_id)
	if not outcome.is_empty():
		if post_behavior == PostQuestBehavior.POST_DIALOGUE:
			_start_post_quest_dialogue(outcome)
		return

	var node := Quests.start_or_resume_node(quest_id)
	if node != null:
		_begin_node(node)
	else:
		push_warning("Quest '%s' has no dialog node to start from." % quest_id)

func _begin_node(node: Quests.DialogNode) -> void:
	_current_node = node
	_line_index = 0
	_in_dialogue = true
	_set_player_locked(true)
	var world := _world()
	if world:
		world.begin_dialogue(self)
	_advance_line()

func _advance_line() -> void:
	var dialogue_box := _get_dialogue_box()
	if dialogue_box == null:
		push_warning("No node in group 'dialogue_box' found.")
		_end_dialogue()
		return

	while _line_index < _current_node.lines.size():
		var line: Dictionary = _current_node.lines[_line_index]
		_line_index += 1
		if not Quests.is_line_visible(quest_id, line):
			continue
		dialogue_box.show_line(line["speaker"], line["text"], _advance_line)
		return

	var available_choices: Array[Quests.ChoiceDef] = []
	for choice in _current_node.choices:
		if Quests.is_choice_visible(quest_id, choice):
			available_choices.append(choice)

	if not available_choices.is_empty():
		dialogue_box.show_choices(available_choices, _on_choice_selected)
	else:
		_end_dialogue()

func _on_choice_selected(target_node_id: String) -> void:
	var next_node := Quests.choose_option(quest_id, target_node_id)
	if next_node != null:
		_begin_node(next_node)
	else:
		push_warning("Quest '%s' points to missing dialog node '%s'." % [quest_id, target_node_id])
		_end_dialogue()

func _end_dialogue() -> void:
	_in_dialogue = false
	_current_node = null
	_set_player_locked(false)

	var dialogue_box := _get_dialogue_box()
	if dialogue_box:
		dialogue_box.hide_box()

	var world := _world()
	if world:
		world.end_dialogue()

	if not Quests.get_outcome(quest_id).is_empty():
		_apply_post_quest_state()

func _start_post_quest_dialogue(outcome: String) -> void:
	var quest := Quests.get_quest(quest_id)
	var post_node_id := "post_" + outcome
	if quest != null and quest.nodes.has(post_node_id):
		_begin_node(quest.nodes[post_node_id])
		return

	var temp_node := Quests.DialogNode.new()
	temp_node.lines.append({ "speaker": name, "text": fallback_post_line })
	_begin_node(temp_node)

func _apply_post_quest_state() -> void:
	match post_behavior:
		PostQuestBehavior.POST_DIALOGUE:
			pass
		PostQuestBehavior.DISABLE_INTERACT:
			disable_interaction()
		PostQuestBehavior.DESPAWN:
			WorldState.mark_consumed(_uid)
			disable_interaction()
			hide()
			queue_free()

func _get_dialogue_box() -> DialogueBox:
	return get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox

func _world() -> World:
	return get_tree().get_first_node_in_group(&"world") as World

func _set_player_locked(locked: bool) -> void:
	var world := _world()
	if world and world.player:
		world.player.set_physics_process(not locked)
