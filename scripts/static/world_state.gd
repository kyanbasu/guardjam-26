class_name WorldState

static var consumed_ids: Dictionary[String, bool] = {}
static var run_seed: int = 0

static func reset() -> void:
	consumed_ids.clear()
	run_seed = randi()
	Quests.reset()

static func mark_consumed(uid: String) -> void:
	if not uid.is_empty():
		consumed_ids[uid] = true

static func is_consumed(uid: String) -> bool:
	return consumed_ids.has(uid)