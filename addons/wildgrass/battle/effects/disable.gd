## Disable (feature 33, step 6f; Cursed Body and the move Disable give
## it), as the reference's:
## its holder's `move` refused for 4 turns, counted at the end of each
## turn. Chosen, "{pokemon}'s {move} is disabled!" (19:595-597); used
## anyway, the same words and nothing more. As it ends, "{pokemon}'s move
## is no longer disabled!" (19:598-600). Gone when the holder leaves.
extends WgBattleEffect

## The move refused.
var move_id: StringName


func _init(disabled: WgMove) -> void:
	name = &"disable"
	move_id = disabled.id
	counter = 4


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or move.id != move_id:
		return []
	return [_words(move)]


func on_move_prevention_user(
	battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if move.id != move_id:
		return &""
	battle.events.append(_words(move))
	return PREVENT


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.disable_ended", {"pokemon": holder.name()}, holder)


func _words(move: WgMove) -> WgBattleEvent:
	return WgBattleEvent.message(
		holder.key("wg.battle.is_disabled"), {"pokemon": holder.name(), "move": move.name}, holder
	)
