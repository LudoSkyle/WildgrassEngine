## The `party` config: how many Pokémon the player carries.
class_name WgPartyConfig
extends WgConfig

## The most Pokémon in the party: the reference's 6.
@export var size := 6
## The story value that gets the index of the Pokémon chosen on the party
## screen (feature 25), -1 if none: the reference's variable 43.
@export var chosen_value := "party_chosen"
## The party screen's keys (actions of the input map) that start moving a
## Pokémon (`move`) or a held item (`move_item`): the reference's X and Y.
## Empty: none.
@export var actions := {"move": "", "move_item": ""}
## The bag's pockets shown to choose an item to hold, in order; empty: all.
@export var hold_pockets: Array[String] = []
## Moves a Pokémon may not forget for another (feature 29): a game's HMs,
## as older games kept them. None by default, as the reference's.
@export var kept_moves: Array[String] = []


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if size < 1:
		problems.append("size %d is below 1; using 6" % size)
		size = 6
	return problems
