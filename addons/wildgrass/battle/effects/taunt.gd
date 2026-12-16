## Taunt (design 39, batch 2), as the reference's: its holder can't use a
## status move. Chosen, "{pokemon} can't use {move} after the taunt!"
## (19:571); used anyway (chosen before the taunt came), the same words
## and nothing more. Counted at the end of each turn; as it ends,
## "{pokemon}'s taunt wore off!" (19:574). Gone when its holder leaves.
extends WgBattleEffect


func _init(turns: int) -> void:
	name = &"taunt"
	counter = turns


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or move.category != WgMove.Category.STATUS:
		return []
	return [_words(move)]


func on_move_prevention_user(
	battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if move.category != WgMove.Category.STATUS:
		return &""
	battle.events.append(_words(move))
	return PREVENT


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.taunt.ended", {"pokemon": holder.name()}, holder)


func _words(move: WgMove) -> WgBattleEvent:
	return WgBattleEvent.message(
		holder.key("wg.battle.taunt.refused"), {"pokemon": holder.name(), "move": move.name}, holder
	)
