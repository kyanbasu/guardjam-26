class_name InteractItem
extends Interactable

enum ItemType {
	QUEST,
	FOOD_SHORT_TERM,
	FOOD,
	WATER
}

@export var item_type: ItemType = ItemType.QUEST
@export var item_amount: int = 1

@export var quest_id: String = ""
@export var quest_task_id: String = ""

func interact() -> void:
	if item_type == ItemType.QUEST:
		if quest_id.is_empty() or quest_task_id.is_empty():
			push_warning("Quest item '%s' is missing quest_id or quest_task_id." % name)
			return
		Quests.complete_task(quest_id, quest_task_id)
	else:
		Inventory.add_item(item_type, item_amount)

	consume()
