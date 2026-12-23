## Its holder out of reach (feature 33, step 5): flying, underground,
## underwater, vanished, between a two-turn move's turns. A move reaches it
## only if it is in `reaching` (Earthquake on a Pokémon underground) or of
## a procedure that reaches anyone (the weather's); one in `doubled` deals
## it twice its damage, as the main games.
extends WgBattleEffect

var reaching: Array[StringName] = []
var procedures: Array[StringName] = []
var doubled: Array[StringName] = []
## True if a sandstorm or hail spares it there.
var sheltered := true


func _init(by: Array, through: Array, twice: Array = []) -> void:
	name = &"out_of_reach"
	reaching.assign(by)
	procedures.assign(through)
	doubled.assign(twice)
	counter = 2


func mod3_multiplier(
	_user: WgBattler, target: WgBattler, move: WgMove, _effectiveness: float
) -> float:
	return 2.0 if target == holder and move.id in doubled else 1.0


func on_move_prevention_target(
	battle: WgBattle, _user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.id in reaching or move.effect in procedures:
		return false
	battle.say("wg.battle.avoided", {"pokemon": target.name()}, target)
	return true
