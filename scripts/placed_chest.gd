class_name placedChest
extends Interactable

signal item_taken(item_type: String)

var inventory : Inventory

@export var texture_long : Texture2D
@export var texture_water : Texture2D
@export var texture_short : Texture2D
@export var texture_chocolat : Texture2D

@onready var spawn_root: Node2D = $Spawn
@onready var slot_left: Sprite2D = $"Spawn/1"
@onready var slot_center: Sprite2D = $Spawn/chosen
@onready var slot_right: Sprite2D = $"Spawn/3"

var inventory_list : Array[String] = []
var chosen : int = 0
var is_selecting : bool = false


func _ready() -> void:
	super._ready()
	is_selecting = false
	if spawn_root:
		spawn_root.visible = false
	refresh_view()


func _process(_delta: float) -> void:
	if not is_selecting:
		return
	if inventory_list.is_empty():
		_close_selection()
		return

	if Input.is_action_just_pressed("left"):
		chosen = posmod(chosen - 1, inventory_list.size())
		visualise_list()
	elif Input.is_action_just_pressed("right"):
		chosen = posmod(chosen + 1, inventory_list.size())
		visualise_list()

func interact() -> void:
	print("no naciskasz e | count: ", inventory_list.size(), " | selecting: ", is_selecting)
	refresh_view()
	print("Inventory -> food: ", Inventory.food, " | water: ", Inventory.water, " | short: ", Inventory.food_short_term, " | chocolat: ", Inventory.chocolat)
	if inventory_list.is_empty():
		return
	refresh_view()
	get_tree().get_root().get_node("test").player.set_physics_process(false)
	print("Inventory -> food: ", Inventory.food, " | water: ", Inventory.water, " | short: ", Inventory.food_short_term, " | chocolat: ", Inventory.chocolat)
	if not is_selecting:
		is_selecting = true
		if spawn_root:
			spawn_root.visible = true
		visualise_list()
	else:
		_give_chosen_item()
		_close_selection()
		get_tree().get_root().get_node("test").player.set_physics_process(true)


func _remove_one_from_source(item_type: String) -> void:
	match item_type:
		"long":
			Inventory.food = max(0, Inventory.food - 1)
		"water":
			Inventory.water = max(0, Inventory.water - 1)
		"short":
			Inventory.food_short_term = max(0, Inventory.food_short_term - 1)
		"chocolat":
			Inventory.chocolat = max(0, Inventory.chocolat - 1)


func build_circle_list() -> Array[String]:
	var items : Array[String] = []

	for i in range(Inventory.food):
		items.append("long")
	for i in range(Inventory.water):
		items.append("water")
	for i in range(Inventory.food_short_term):
		items.append("short")
	for i in range(Inventory.chocolat):
		items.append("chocolat")

	return items


func _give_chosen_item() -> void:
	if inventory_list.is_empty():
		return

	var idx := posmod(chosen, inventory_list.size())
	var item_type := inventory_list[idx]

	_remove_one_from_source(item_type)
	item_taken.emit(item_type)
	refresh_view()




func _close_selection() -> void:
	is_selecting = false
	if spawn_root:
		spawn_root.visible = false


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_close_selection()
	super._on_body_exited(body)


func refresh_view() -> void:
	inventory_list = build_circle_list()
	if inventory_list.is_empty():
		chosen = 0
	else:
		chosen = posmod(chosen, inventory_list.size())
	visualise_list()





func visualise_list() -> void:
	var count := inventory_list.size()
	if count == 0:
		slot_left.texture = null
		slot_center.texture = null
		slot_right.texture = null
		return

	var idx_left := posmod(chosen - 1, count)
	var idx_center := posmod(chosen, count)
	var idx_right := posmod(chosen + 1, count)

	slot_left.texture = get_texture_for_item(inventory_list[idx_left])
	slot_center.texture = get_texture_for_item(inventory_list[idx_center])
	slot_right.texture = get_texture_for_item(inventory_list[idx_right])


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
