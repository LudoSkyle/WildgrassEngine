## What a battler does this turn (feature 33): a move, a switch, running,
## an item.
class_name WgBattleChoice
extends RefCounted

## `move`, `switch`, `run` or `item`; `mega`, a Mega Evolution the battle
## plays (step 11); `shift`, a triple's end to the middle; `rotate`, a
## rotation the battle plays (feature 46); `none`, nothing, an effect's
## (Commander); in a Safari battle (feature 53), `item` its ball, `run`,
## `bait` and `mud`.
var kind: StringName = &"move"
## The move's index among its moves; -1: Struggle. An item's: the move it
## gives PP to, -1 if none.
var move := 0
## The target's side and position.
var target_side := 1
var target_position := 0
## The party's index of the Pokémon sent out, or that an item is used on
## (-1: none, a ball's).
var party_index := -1
## The item used.
var item: StringName = &""
## The move an effect forces (a two-turn move's second turn): used without
## its PP, whatever `move` says.
var forced: WgMove = null
## A move's user Mega Evolves first (step 11), if it may
## (`WgBattle.can_mega_evolve()`).
var mega := false
## In a rotation battle (feature 46), the front first rotates the one at
## its back on this side (`left`, `right`) in, if it may
## (`WgBattle.can_rotate()`): `move` is then that one's, which uses it this
## turn. Empty: no rotation.
var rotate: StringName = &""


## Use its move `index` on the foe at `position` (side 1).
static func use(index: int, side := 1, position := 0) -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.move = index
	choice.target_side = side
	choice.target_position = position
	return choice


static func switch_to(index: int) -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.kind = &"switch"
	choice.party_index = index
	return choice


## Move to a triple's middle (`WgBattle.can_shift()`).
static func shift() -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.kind = &"shift"
	return choice


## Do nothing, by an effect (`forced_choice()`).
static func nothing() -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.kind = &"none"
	return choice


## Throw bait at a Safari battle's Pokémon (feature 53).
static func bait() -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.kind = &"bait"
	return choice


## Throw mud at a Safari battle's Pokémon (feature 53).
static func mud() -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.kind = &"mud"
	return choice


static func run() -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.kind = &"run"
	return choice


## Use the item `id` from the bag on the party's Pokémon `index` (-1: none,
## a ball), giving PP to its move `move_index` (-1: none).
static func use_item(id: StringName, index := -1, move_index := -1) -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.kind = &"item"
	choice.item = id
	choice.party_index = index
	choice.move = move_index
	return choice


## The move `forced`, by an effect, on the battler at `position` of `side`:
## no slot, so no PP spent.
static func force(forced_move: WgMove, side := 1, position := 0) -> WgBattleChoice:
	var choice := use(-1, side, position)
	choice.forced = forced_move
	return choice
