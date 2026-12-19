## Throat Chop's (design 41, batch 11), as the reference's: its holder
## can't use a sound move. Chosen, "The effects of Throat Chop prevent
## {pokemon} from using certain moves!" (59:1860); used anyway (chosen
## before), the same words and nothing more. Counted at the end of each
## turn, silently; gone when its holder leaves.
extends WgBattleEffect


func _init(turns: int) -> void:
	name = &"throat_chop"
	counter = turns


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or not move.has_flag(&"sound"):
		return []
	return [_words()]


func on_move_prevention_user(
	battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if not move.has_flag(&"sound"):
		return &""
	battle.events.append(_words())
	return PREVENT


func _words() -> WgBattleEvent:
	return WgBattleEvent.message(
		holder.key("wg.battle.throat_chop"), {"pokemon": holder.name()}, holder
	)
