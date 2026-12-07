## Its holder out of reach (feature 33, step 5): flying, underground,
## underwater, vanished, between a two-turn move's turns. A move reaches it
## only if it is in `reaching` (Earthquake on a Pokémon underground) or of
## a procedure that reaches anyone (the weather's).
extends WgBattleEffect

var reaching: Array[StringName] = []
var procedures: Array[StringName] = []


func _init(by: Array, through: Array) -> void:
	name = &"out_of_reach"
	reaching.assign(by)
	procedures.assign(through)
	counter = 2


func on_move_prevention_target(
	battle: WgBattle, _user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.id in reaching or move.effect in procedures:
		return false
	battle.say("wg.battle.avoided", {"pokemon": target.name()}, target)
	return true
