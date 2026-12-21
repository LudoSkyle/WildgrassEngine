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
## The moves the party screen uses by the engine's own work (feature 42),
## each a built-in use's name (`WgFieldMoves`): `share_hp`, `sweet_scent`,
## `defog`, `fly`. Such a move is offered whatever its common event, and this use
## wins, as the reference's moves of its own process; Defog is the main
## games'. A game's `WgFieldMoves.add()` wins over it.
@export var field_moves: Dictionary = {
	"milk_drink": "share_hp",
	"soft_boiled": "share_hp",
	"sweet_scent": "sweet_scent",
	"defog": "defog",
	"fly": "fly",
}
## The weathers Defog blows away (feature 42): fog, as the main games'.
@export var defog_weathers: Array[String] = ["fog"]
## Every this many steps the player counts on the map, each poisoned
## Pokémon of the party is hurt (`Wildgrass.field_steps`): the main games'
## 4, up to the fourth generation (the reference's 8). 0: never, as from the
## fifth.
@export var poison_steps := 4
## What each status hurts by then, in HP: the reference's 1, and 2 badly
## poisoned. A status not here is not hurt.
@export var poison_damage: Dictionary[String, int] = {"poison": 1, "toxic": 2}
## The abilities whose Pokémon poison does not hurt on the map: Immunity, as
## the reference's.
@export var poison_spared: Array[String] = ["immunity"]
## A story flag: while it holds, poison knocks a Pokémon out at 0 HP, as the
## first three generations'; else, brought down to 1 HP, it is cured, as
## the fourth's and the reference's (its switch 77). Empty: never.
@export var poison_faint_flag := ""
## The flash as poison hurts: the reference's purple, half seen. Clear:
## none.
@export var poison_flash := Color8(123, 55, 123, 128)
## Every this many steps, one time in two, the party gains friendship by
## walking: 128, as the main games' and the reference's. 0: never.
@export var friendship_steps := 128
## The friendship walking gives a Pokémon, under 100, under 200, from 200:
## the sixth and seventh generations' and the reference's.
@export var walking_friendship: Array[int] = [2, 2, 1]


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for move: Variant in field_moves.keys():
		var use := StringName(str(field_moves[move]))
		if use not in WgFieldMoves.BUILT_IN:
			problems.append("field_moves: '%s' is no use for %s; left out" % [use, move])
			field_moves.erase(move)
	if size < 1:
		problems.append("size %d is below 1; using 6" % size)
		size = 6
	if walking_friendship.size() != 3:
		problems.append(
			"walking_friendship: %d values, not 3; using 2, 2, 1" % walking_friendship.size()
		)
		walking_friendship.assign([2, 2, 1])
	if evolutions_of not in ["own", "own_or_zero", "zero"]:
		problems.append(
			"evolutions_of: '%s' is not own, own_or_zero or zero; using own_or_zero" % evolutions_of
		)
		evolutions_of = "own_or_zero"
	return problems
