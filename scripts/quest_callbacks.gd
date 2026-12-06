extends Node

var world : World

var act1_count:
	set(val):
		_act1_count = val
		print("tasks done: %s" % act1_count)
		if act1_count >= 4:
			world.after_dialog.connect(_next_act_queued)
	get():
		return _act1_count

var _act1_count := 0

var act2_count:
	set(val):
		world.clock.go_to_next_timestamp(val - _act2_count)
		_act2_count = val
		if _act2_count >= 3:
			world.after_dialog.connect(_act2_end)
	get():
		return _act2_count

var _act2_count := 0

func _ready() -> void:
	world = get_parent()
	# generator
	Quests.add_outcome_callback("agregator_act1_self", "repaired_by_yourself", _on_generator_fixed)
	Quests.add_outcome_callback("agregat_act1_old_man", "repaired_by_old_man", _on_generator_fixed)
	Quests.add_outcome_callback("act2_agregat_self", "accepted", _on_generator_fixed)
	Quests.add_outcome_callback("act2_old_man_happy_agregat_done", "accepted", _on_generator_fixed)

	# Akt 1
	Quests.add_outcome_callback("act1_calming_down_chef", "", _on_act1_count)
	Quests.add_outcome_callback("act1_calming_married_couple", "", _on_act1_count)
	Quests.add_outcome_callback("act1_mother", "", _on_act1_count)
	Quests.add_outcome_callback("act1_choosing_safe_place", "", _on_act1_count)

	# Akt 2
	Quests.add_outcome_callback("act2_beginning", "death", _act2_early_death)
	Quests.add_outcome_callback("act2_beginning", "live", _act2_live)

	Quests.add_outcome_callback("act2_babcia_szalik", "accepted", _on_act2_count_15)
	Quests.add_outcome_callback("act2_husband", "accepted", _on_act2_count_15)
	Quests.add_outcome_callback("act2_water_quest", "accepted", _on_act2_count_15)
	Quests.add_outcome_callback("act2_water_quest", "acceptedSolo", _on_act2_count_30)
	Quests.add_outcome_callback("act2_old_man_happy_agregat_done", "accepted", _on_act2_count_15)
	Quests.add_outcome_callback("act2_agregat_self", "accepted", _on_act2_count_45)

	Quests.add_outcome_callback("act2_outro", "", _end_game)
	Quests.add_outcome_callback("endingos", "", _credits)

func _on_generator_fixed(_quest_id: String, _task_id: String) -> void:
	world._toggle_light(true)

func _on_act1_count(_quest_id: String, _task_id: String) -> void:
	act1_count += 1

func _on_act2_count_15(_quest_id: String, _task_id: String) -> void:
	act2_count += 1

func _on_act2_count_30(_quest_id: String, _task_id: String) -> void:
	act2_count += 2

func _on_act2_count_45(_quest_id: String, _task_id: String) -> void:
	act2_count += 3

func _next_act_queued():
	world.after_dialog.disconnect(_next_act_queued)
	world._next_act()

func _act2_early_death(_quest_id: String, _task_id: String) -> void:
	print("diasjfiafasiof")
	world.after_dialog.connect(world._end_screen.bind("Nie żyjesz..."))

func _act2_live(_quest_id: String, _task_id: String) -> void:
	print("diasjfiafasiof liveeeeee")
	world.after_dialog.connect(world.player.start_quick_time_event)

func _act2_end() -> void:
	world.after_dialog.disconnect(_act2_end)
	var qst = load("res://prefabs/act2_end_quest.tscn").instantiate()
	world.player.add_child.call_deferred(qst)

func _end_game(_quest_id: String, _task_id: String) -> void:
	var qst = load("res://prefabs/game_end_dialog.tscn").instantiate()
	world.player.add_child.call_deferred(qst)

func _credits(_quest_id: String, _task_id: String) -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/Credits.tscn")

