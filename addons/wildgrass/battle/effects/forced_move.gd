## A move its holder must use again next turn, chosen by no one, without
## its PP (feature 33, step 5): a two-turn move's second turn, Outrage's
## rampage. It aims at the side and position aimed at first.
extends WgBattleEffect

var move: WgMove
var target_side := 1
var target_position := 0


func _init(forced: WgMove, aimed: WgBattler, turns: int) -> void:
	name = &"forced_move"
	move = forced
	if aimed != null:
		target_side = aimed.side
		target_position = aimed.position
	counter = turns


func forced_choice(_battle: WgBattle) -> WgBattleChoice:
	return WgBattleChoice.force(move, target_side, target_position)
