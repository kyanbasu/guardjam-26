class_name InteractQuest
extends Interactable

var world : World

enum PostQuestBehavior {
	POST_DIALOGUE,    # Keep chatting after the quest resolves
	DISABLE_INTERACT, # Stay visible, but stop accepting interaction
	DESPAWN,          # Leave the room for good
	FADE_OUT_DESPAWN  # Fade away, then leave for good (used for quest chains)
}

@export_group("Quest")
@export var quest_id: String = ""
@export_group("Quest End")
@export var post_behavior: PostQuestBehavior = PostQuestBehavior.DISABLE_INTERACT
## Optional condition deciding when post_behavior runs. Use the same syntax as
## quest files; unqualified conditions read this NPC's quest, e.g.
## "if_outcome helped_chef" or "if_not_outcome refused". Leave empty to apply
## the post behavior after any outcome.
@export_multiline var post_condition: String = ""
## Post behavior used when post_condition does not pass. Defaults to ordinary
## post-dialogue so a gated fade-out never leaves the NPC silently inert.
@export var post_behavior_fallback: PostQuestBehavior = PostQuestBehavior.POST_DIALOGUE
@export var fallback_post_line: String = "Thanks again for your help."
## Seconds spent fading out when the quest ends with FADE_OUT_DESPAWN.
@export_range(0.0, 5.0, 0.05, "suffix:s") var despawn_fade_time: float = 0.5

@export var activate_on_entry : bool = false

var _current_node: Quests.DialogNode = null
var _line_index: int = 0
var _in_dialogue: bool = false

func _get_condition_scope() -> String:
	return quest_id

func _get_configuration_warnings() -> PackedStringArray:
	var warnings := super._get_configuration_warnings()
	var trimmed := post_condition.strip_edges()
	if not trimmed.is_empty() and not Quests.condition_text_is_valid(trimmed):
		warnings.append(
			"post_condition is invalid. Use pairs such as 'if_outcome outcome_id'."
		)
	return warnings

func _on_ready() -> void:
	if quest_id.is_empty():
		return
	if not Quests.get_outcome(quest_id).is_empty():
		_apply_post_quest_state(false)
	world = get_tree().get_first_node_in_group(&"world") as World

func _post_state_applies() -> bool:
	var trimmed := post_condition.strip_edges()
	if trimmed.is_empty():
		return true
	if not Quests.condition_text_is_valid(trimmed):
		push_warning(
			"Invalid post_condition '%s' on '%s'; post behavior skipped." % [post_condition, name]
		)
		return false
	return Quests.conditions_text_pass(quest_id, trimmed)

func _effective_post_behavior() -> PostQuestBehavior:
	return post_behavior if _post_state_applies() else post_behavior_fallback

func interact() -> void:
	if quest_id.is_empty():
		push_warning("InteractQuest '%s' has no quest_id." % name)
		return

	if not _spawn_active:
		return

	world.player.animated_sprite_2d.play("Idle")

	if _in_dialogue:
		_advance_line()
		return

	var outcome := Quests.get_outcome(quest_id)
	if not outcome.is_empty():
		if _effective_post_behavior() == PostQuestBehavior.POST_DIALOGUE:
			_start_post_quest_dialogue(outcome)
		print("Outcome dialogu: " + str(outcome))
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

	world.on_dialogue_end()

	var dialogue_box := _get_dialogue_box()
	if dialogue_box:
		dialogue_box.hide_box()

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

func _apply_post_quest_state(animate: bool = true) -> void:
	match _effective_post_behavior():
		PostQuestBehavior.POST_DIALOGUE:
			pass
		PostQuestBehavior.DISABLE_INTERACT:
			disable_interaction()
		PostQuestBehavior.DESPAWN:
			_despawn(false)
		PostQuestBehavior.FADE_OUT_DESPAWN:
			_despawn(animate)

func _despawn(animate: bool) -> void:
	WorldState.mark_consumed(_uid)
	disable_interaction()
	
	for child in get_children():
		if child is Interactable:
			child.disable_interaction()

	if _spawn_tween != null and _spawn_tween.is_valid():
		_spawn_tween.kill()
	_spawn_tween = null

	if not animate or despawn_fade_time <= 0.0 or not is_inside_tree():
		visible = false
		queue_free()
		return

	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, despawn_fade_time)
	tween.tween_callback(func() -> void:
		visible = false
		queue_free()
	)

func _get_dialogue_box() -> DialogueBox:
	return get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox

func _set_player_locked(locked: bool) -> void:
	if world and world.player:
		world.player.set_physics_process(not locked)

func _on_body_entered(body: Node2D) -> void:
	if quest_id == "":
		return

	if not activate_on_entry:
		super(body)
		return

	if body is not Player:
		return
	interact()
