extends QuestEventListener

func _ready() -> void:
	super()
	if WorldState.is_consumed("kitchendoor"):
		get_parent().monitoring = true

func _on_outcome_set(quest_id: String, _outcome: String) -> void:
	if quest_id == "act1_calming_down_chef" and _outcome == "accepted":
		WorldState.mark_consumed("kitchendoor")
		get_parent().monitoring = true