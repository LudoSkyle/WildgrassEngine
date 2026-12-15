## One objective of a quest: done once `amount` of `kind` toward `target`
## have been recorded.
class_name WgQuestObjective
extends Resource

## What is counted: `speak_to`, `obtain_item`, `catch_pokemon`, `custom`…
@export var kind: StringName = &""
## What it is counted toward: an item, a character's index…; empty: anything.
@export var target := ""
## What a Pokémon counted toward it must be, besides its species
## (`target`): `number` (its species' national number), `types` (each of
## them), `nature`, `min_level`, `max_level` (both counted), `level`.
@export var conditions: Dictionary = {}
## How many make it done.
@export var amount := 1
## Counts for nothing until revealed.
@export var hidden := false
## Its arguments as written, for the game's quest book.
@export var args: Array = []
## Who it names in the quest book (`speak_to`, `beat_npc`: the character's
## name); empty: its target.
@export var name := ""
## Its line in the quest book, instead of its kind's (a text or a key);
## empty: its kind's, `wg.quests.goal.<kind>`.
@export var text := ""
