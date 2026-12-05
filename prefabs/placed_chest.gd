class_name placedChest
extends Node2D

var inventory : Inventory

@export var texture_long : Texture2D
@export var texture_water : Texture2D
@export var texture_short : Texture2D
@export var texture_chocolat : Texture2D

# Skala w górę (np. 2.0 = 2x większe, 3.0 = 3x większe)
@export var slot_scale : Vector2 = Vector2(2.0, 2.0)

@onready var slot_left: Sprite2D = $"Spawn/1"
@onready var slot_center: Sprite2D = $Spawn/chosen
@onready var slot_right: Sprite2D = $"Spawn/3"

var ekwipunek : Array[String] = []
var chosen : int = 0


func _ready() -> void:
	slot_left.scale = slot_scale
	slot_center.scale = slot_scale
	slot_right.scale = slot_scale
	refresh_view()


func _process(_delta: float) -> void:
	if ekwipunek.is_empty():
		return

	if Input.is_action_just_pressed("left"):
		chosen = posmod(chosen - 1, ekwipunek.size())
		visualise_list()
	elif Input.is_action_just_pressed("right"):
		chosen = posmod(chosen + 1, ekwipunek.size())
		visualise_list()


func refresh_view() -> void:
	ekwipunek = build_circle_list()
	if ekwipunek.is_empty():
		chosen = 0
	else:
		chosen = posmod(chosen, ekwipunek.size())
	visualise_list()


func build_circle_list() -> Array[String]:
	var items : Array[String] = []

	# Testowe wartości (14 elementów łącznie):
	for i in range(3):
		items.append("long")
	for i in range(6):
		items.append("water")
	for i in range(2):
		items.append("short")
	for i in range(3):
		items.append("chocolat")

	# Gdy podłączysz już `inventory`, zamień powyższe na:
	# if inventory == null:
	# 	return items
	# for i in range(inventory.food):
	# 	items.append("long")
	# for i in range(inventory.water):
	# 	items.append("water")
	# for i in range(inventory.food_short_term):
	# 	items.append("short")
	# for i in range(inventory.chocolat):
	# 	items.append("chocolat")

	return items


func visualise_list() -> void:
	var count := ekwipunek.size()
	if count == 0:
		slot_left.texture = null
		slot_center.texture = null
		slot_right.texture = null
		return

	var idx_left := posmod(chosen - 1, count)
	var idx_center := posmod(chosen, count)
	var idx_right := posmod(chosen + 1, count)

	slot_left.texture = get_texture_for_item(ekwipunek[idx_left])
	slot_center.texture = get_texture_for_item(ekwipunek[idx_center])
	slot_right.texture = get_texture_for_item(ekwipunek[idx_right])


func get_texture_for_item(item_type: String) -> Texture2D:
	match item_type:
		"long":
			return texture_long
		"water":
			return texture_water
		"short":
			return texture_short
		"chocolat":
			return texture_chocolat
		_:
			return null
