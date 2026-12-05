extends QuestEventListener

func _ready() -> void:
	super()
	if WorldState.is_consumed("kitchendoor"):
		get_parent().monitoring = true

func _on_outcome_set(quest_id: String, _outcome: String) -> void:
	print("aaaaaaaaaaaaaaa")
	if quest_id == "act1_calming_down_chef" and _outcome == "accepted":
		print("accepted")
		WorldState.mark_consumed("kitchendoor")
		print("aaaaaaaaaaaaaaa")
		get_parent().monitoring = true