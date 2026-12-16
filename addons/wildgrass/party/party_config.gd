## The `party` config: how many Pokémon the player carries.
class_name WgPartyConfig
extends WgConfig

## The most Pokémon in the party: the reference's 6.
@export var size := 6
## A story flag set when a Pokémon received went to a box, cleared when it
## joined the party (the reference's switch 9); empty: none.
@export var stored_flag := ""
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
## The held item that stops every evolution, whatever its reason, as the
## reference's (feature 29): the Everstone. Empty: none.
@export var everstone := "everstone"
## Whose evolutions a form follows (feature 29): `own`, its own;
## `own_or_zero`, its own, else form 0's when it has none (the
## reference's); `zero`, form 0's always.
@export var evolutions_of := "own_or_zero"
## A script whose methods answer the evolutions' `check` conditions by
## name, each called with the Pokémon and the party, true if it holds
## (feature 29). Empty: only the `evolution_check` hook answers them.
@export var evolution_checks := ""
## An evolution into a key leaves another Pokémon behind (feature 29), its
## `species`, if the party has a place and the bag an `item`, used up: a
## copy of it but its name, held item, status and ribbons, in that item.
## Nincada's Shedinja, as the main games' and the reference's.
@export var left_behind: Dictionary = {"ninjask": {"species": "shedinja", "item": "poke_ball"}}
## The abilities of the party's first Pokémon that make its eggs hatch
## twice as fast, as the reference's: Magma Armor, Flame Body, Steam
## Engine.
@export var faster_hatching: Array[String] = ["magma_armor", "flame_body", "steam_engine"]
## A Pokémon's friendship as it hatches: the reference's 120.
@export var hatched_friendship := 120


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if size < 1:
		problems.append("size %d is below 1; using 6" % size)
		size = 6
	if evolutions_of not in ["own", "own_or_zero", "zero"]:
		problems.append(
			"evolutions_of: '%s' is not own, own_or_zero or zero; using own_or_zero" % evolutions_of
		)
		evolutions_of = "own_or_zero"
	return problems
