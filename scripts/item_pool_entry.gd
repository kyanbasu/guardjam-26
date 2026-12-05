class_name ItemPoolEntry
extends Resource

# One item definition that can be placed on a random ItemSpawnMarker each run.

@export var item_type: InteractItem.ItemType = InteractItem.ItemType.FOOD

@export_category("Placement")
# How many separate pickups this entry places on the map.
# This is the only field that decides how many markers are used.
@export_range(1, 99, 1) var spawn_count: int = 1

@export_category("Pickup")
# How much a single pickup adds to the inventory.
@export_range(1, 99, 1) var amount_per_pickup: int = 1
@export var tooltip: String = "Interakcja"

@export_category("Quest Item")
@export var quest_id: String = ""
@export var quest_task_id: String = ""
@export var quest_item_name: String = ""
@export var extra_quest_task_id: String = ""
@export var set_flag: String = ""
@export var set_flag_if_not_started: bool = false

@export_category("Visual")
@export var texture: Texture2D = preload("res://icon.svg")
@export var texture_scale: Vector2 = Vector2(4.0, 4.0)
@export var texture_modulate: Color = Color(1, 1, 1, 1)
const ITEM_MATERIAL = preload("uid://cc3qiewuwsbap")


func apply_to(item: InteractItem) -> void:
	texture_scale = Vector2(4.0, 4.0)
	item.item_type = item_type
	item.item_amount = amount_per_pickup
	item.tooltip = tooltip
	item.quest_id = quest_id
	item.quest_task_id = quest_task_id
	item.quest_item_name = quest_item_name
	item.extra_quest_task_id = extra_quest_task_id
	item.set_flag = set_flag
	item.set_flag_if_not_started = set_flag_if_not_started

func add_visual(item: InteractItem) -> void:
	if texture == null:
		return

	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = texture
	sprite.scale = texture_scale
	sprite.modulate = texture_modulate
	sprite.material = ITEM_MATERIAL
	item.add_child(sprite)
