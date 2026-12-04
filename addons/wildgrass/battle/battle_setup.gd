## What a battle is (feature 33): who fights, and its rules.
class_name WgBattleSetup
extends RefCounted

## `wild` or `trainer`.
var kind: StringName = &"wild"
## The player's Pokémon (side 0), then the foe's (side 1), in party order.
var sides: Array[Array] = [[], []]
## The player may run away.
var can_flee := true
## Losing does not send the player back (step 3).
var can_lose := false


## A wild battle against `foe`, the party's Pokémon on the player's side.
static func wild(party: Array, foe: Array) -> WgBattleSetup:
	var setup := WgBattleSetup.new()
	setup.sides = [party.duplicate(), foe.duplicate()]
	return setup
