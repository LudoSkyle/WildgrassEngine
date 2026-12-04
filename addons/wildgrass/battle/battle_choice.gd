## What a battler does this turn (feature 33): a move, a switch, running.
class_name WgBattleChoice
extends RefCounted

## `move`, `switch` or `run`.
var kind: StringName = &"move"
## The move's index among its moves; -1: Struggle.
var move := 0
## The target's side and position.
var target_side := 1
var target_position := 0
## The party's index of the Pokémon sent out.
var party_index := -1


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


static func run() -> WgBattleChoice:
	var choice := WgBattleChoice.new()
	choice.kind = &"run"
	return choice
