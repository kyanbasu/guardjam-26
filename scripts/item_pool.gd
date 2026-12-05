class_name ItemPool
extends Resource

# Every entry is placed exactly once per run. Entries are assigned to a random
# subset of the ItemSpawnMarker nodes with the same pool_id (there should be
# more markers than entries, otherwise some entries cannot be placed).

@export_category("Pool")
# The main pool assigned to World.item_pool always behaves as "default".
# Set this to a unique id for pools added to World.tagged_item_pools.
@export var pool_id: StringName = &"default"

@export_category("Items")
@export var entries: Array[ItemPoolEntry] = []
