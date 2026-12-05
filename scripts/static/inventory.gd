class_name Inventory

static var food_short_term: int = 0
static var food: int = 0
static var water: int = 0
static var chocolat = 0

static func reset() -> void:
	food_short_term = 0
	food = 0
	water = 0
	chocolat = 0

static func add_item(item_type: InteractItem.ItemType, amount: int = 1) -> void:
	match item_type:
		InteractItem.ItemType.FOOD_SHORT_TERM:
			food_short_term += amount
		InteractItem.ItemType.FOOD:
			food += amount
		InteractItem.ItemType.WATER:
			water += amount
		InteractItem.ItemType.CHOCOLAT:
			chocolat += amount
		_:
			push_warning("Cannot add item type '%s' to the inventory." % item_type)
