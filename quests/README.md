# Quest Chaining

Quests can chain across NPCs, rooms, and outcomes without code.

## 1. End the first quest with a fade-out

Select the NPC that owns the first quest and set:

- `post_behavior` → **Fade Out Despawn** (`3`)
- `post_condition` → the outcome that should trigger the chain, for example:

```text
if_outcome helped_chef
```

`post_condition` is optional. If it is empty, the NPC fades out after **any**
outcome. Use it when only one result should move the character, such as
`if_outcome helped_chef` so a refusal leaves the NPC in place.

When a gated `post_condition` does **not** pass, the NPC uses
`post_behavior_fallback` (default: post-dialogue). That keeps the NPC useful
instead of leaving it visible but silent. Add a `post_<outcome>` node to the
quest file if you want a specific line, for example `[post_refused]`.

The NPC is marked consumed, so it stays gone when its room is reloaded.

## 2. Place the next NPC where it should appear

Put a second NPC in the same room or another room. Give it:

- `quest_id` → the next quest
- `spawn_condition` → why it should appear, for example:

```text
if_outcome chef_knife:helped_chef
```

The NPC stays hidden and non-interactable until the condition passes, then it
fades in. If the condition stops passing (for example a flag is cleared), it
fades out again. Conditions are live, so this also works when both NPCs are
already in the loaded room.

## Condition syntax

`spawn_condition` and `post_condition` use the same condition language as quest
files:

```text
if_task quest_id:task_id
if_not_task quest_id:task_id
if_outcome quest_id:outcome_id
if_not_outcome quest_id:outcome_id
if_flag quest_id:flag_name
if_not_flag quest_id:flag_name
```

You can combine several conditions; all must pass:

```text
if_outcome chef_knife:helped_chef if_not_task kid_candy:give_candy
```

In `post_condition`, leave off the `quest_id:` prefix to read the NPC's own
quest:

```text
if_outcome helped_chef
```

In `spawn_condition`, use the prefix to read another quest:

```text
if_outcome chef_knife:helped_chef
```

If you leave off the prefix, the NPC's own `quest_id` is used.

## Same NPC, different room

A chain does not need the same node. The simplest and safest setup is two NPCs:
the first fades out, and the second one appears elsewhere by checking the first
quest's outcome or task. This also lets the second NPC use a different sprite,
dialogue, quest, and post behavior.

## Example in this project

- `hallway_0.tscn` — the Chef owns `chef_knife`, uses
  `post_behavior = Fade Out Despawn`, and only fades for
  `if_outcome helped_chef`.
- `kitchen.tscn` — a second Chef owns `chef_followup` and uses
  `spawn_condition = if_outcome chef_knife:helped_chef`.
- `quests/chef_followup.txt` — the follow-up quest.

Helping the Chef makes him disappear from the hallway and appear in the kitchen
with a new quest. Refusing him leaves him in the hallway.

## Task callbacks

Quests emit events when a task is completed, an outcome is set, or a flag
changes. This is how you run custom logic, such as switching on a light after
the generator is fixed.

### Option A: QuestEventListener node (recommended)

Add a `QuestEventListener` node to the scene and set:

- `quest_id` → the quest to watch
- `task_id` → the task to watch (leave empty for any task)
- `outcome_id` → optional outcome to watch (leave empty for any outcome)
- `flag_name` → set this to also react to a flag; leave empty to ignore flags
- `replay_on_ready` → fire again for events that already happened (default on)

Then either connect the `task_completed` / `outcome_set` / `flag_changed`
signals in the editor, or attach a script that extends it:

```gdscript
extends QuestEventListener

@export var light_path: NodePath

func _on_task_completed(quest_id: String, task_id: String) -> void:
	if quest_id == "generator" and task_id == "fix_generator":
		var light := get_node_or_null(light_path)
		if light is CanvasItem:
			light.visible = true
```

Because `replay_on_ready` is on, the light also switches on when you re-enter
the room after finishing the task.

### Option B: code callbacks

```gdscript
func _ready() -> void:
	Quests.add_task_callback("generator", "fix_generator", _on_generator_fixed)
	Quests.add_outcome_callback("chef_knife", "helped_chef", _on_chef_helped)
	Quests.add_flag_callback("generator", "power_restored", _on_power_changed)

func _on_generator_fixed(_quest_id: String, _task_id: String) -> void:
	%Light.visible = true
```

Callbacks only fire when a value actually changes. Completing the same task
twice does not fire the callback twice, and `set_flag`/`clear_flag` only fire
when the flag flips.

- `scripts/quest_event_listener.gd` — the listener node
- `scripts/static/quests.gd` — `add_task_callback`, `add_outcome_callback`,
  `add_flag_callback`, and the raw `add_*_listener` variants
