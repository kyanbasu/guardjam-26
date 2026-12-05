@tool
class_name ItemSpawnMarker
extends Marker2D

# Place these in room scenes. Each run every pool is distributed over a random
# subset of the enabled markers that use the same pool_id.

@export var enabled: bool = true

@export_category("Pool")
# Only items from the pool with this id can spawn here.
# Leave it as "default" to use the main item_pool on the World node.
@export var pool_id: StringName = &"default"

@export_category("Identity")
# Optional stable identifier. Leave empty to use the marker's path in the room.
# Set this if the marker may be renamed or moved in the scene tree, so that
# already-spawned items keep their identity for the whole run.
@export var stable_id: StringName = &""

func get_pool_id() -> StringName:
	return pool_id if not pool_id.is_empty() else &"default"

func get_marker_key(path_in_room: NodePath) -> String:
	if stable_id.is_empty():
		return String(path_in_room)
	return String(stable_id)
