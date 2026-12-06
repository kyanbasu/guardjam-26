class_name InteractItem
extends Interactable

enum ItemType {
	QUEST,
	FOOD_SHORT_TERM,
	FOOD,
	WATER,
	CHOCOLAT
}

const POP = preload("uid://dg7e1bpw21wqq")


static var item_tr : Array[String] = ["", "żywność krótkoterminowa", "żywność", "woda", "czekoladka"]

@export var item_type: ItemType = ItemType.QUEST
@export var item_amount: int = 1

@export var quest_id: String = ""
@export var quest_task_id: String = ""
@export var quest_item_name: String = ""
# Optional branch replacement task completed by the same pickup.
@export var extra_quest_task_id: String = ""
# Optional flag set by the pickup. With set_flag_if_not_started, it only fires
# when the item is collected before the quest has been started.
@export var set_flag: String = ""
@export var set_flag_if_not_started: bool = false

func _get_condition_scope() -> String:
	return quest_id

func interact() -> void:
	if item_type == ItemType.QUEST:
		if quest_id.is_empty() or quest_task_id.is_empty():
			push_warning("Quest item '%s' is missing quest_id or quest_task_id." % name)
			return
		Quests.complete_task(quest_id, quest_task_id)
		if not extra_quest_task_id.is_empty():
			Quests.complete_task(quest_id, extra_quest_task_id)
		if not set_flag.is_empty() and (not set_flag_if_not_started or not Quests.is_started(quest_id)):
			Quests.set_flag(quest_id, set_flag)
	else:
		Inventory.add_item(item_type, item_amount)
		AudioManager.play(POP)

	consume()
