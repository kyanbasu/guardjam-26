extends Node

var world : World

var act1_count:
	set(val):
		_act1_count = val
		print("tasks done: %s" % act1_count)
		if act1_count >= 4:
			world.next_act_queued = true
		if OS.has_feature("editor") and act1_count >= 1:
			world.next_act_queued = true
	get():
		return _act1_count

var _act1_count := 0

func _ready() -> void:
	world = get_parent()
	# generator
	Quests.add_outcome_callback("agregator_act1_self", "repaired_by_yourself", _on_generator_fixed)
	Quests.add_outcome_callback("agregat_act1_old_man", "repaired_by_old_man", _on_generator_fixed)

	# Akt 1
	Quests.add_outcome_callback("act1_calming_down_chef", "", _on_act1_count)
	Quests.add_outcome_callback("act1_calming_married_couple", "", _on_act1_count)
	Quests.add_outcome_callback("act1_mother", "", _on_act1_count)
	Quests.add_outcome_callback("act1_choosing_safe_place", "", _on_act1_count)

func _on_generator_fixed(_quest_id: String, _task_id: String) -> void:
	world._toggle_light(true)

func _on_act1_count(_quest_id: String, _task_id: String) -> void:
	act1_count += 1