class_name QuestLog
extends PanelContainer

@onready var quests_container: VBoxContainer = $MarginContainer/QuestsContainer

func _ready() -> void:
	Quests.on_state_changed = refresh
	refresh()

func refresh() -> void:
	for child in quests_container.get_children():
		quests_container.remove_child(child)
		child.queue_free()

	var has_active_quests := false

	for quest_id: String in Quests.definitions:
		if not Quests.is_active(quest_id):
			continue

		var quest := Quests.get_quest(quest_id)
		if quest == null:
			continue

		has_active_quests = true

		var title_label := Label.new()
		title_label.text = quest.title
		title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		quests_container.add_child(title_label)

		for item in Quests.get_checklist(quest_id):
			var task_label := Label.new()
			var done: bool = item["done"]
			var box := "[✓]" if done else "[ ]"
			task_label.text = "  %s %s" % [box, item["tooltip"]]
			task_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if done:
				task_label.modulate = Color(0.65, 0.65, 0.65, 0.8)
			quests_container.add_child(task_label)

	# Hide the HUD panel when there is nothing to show.
	visible = has_active_quests
