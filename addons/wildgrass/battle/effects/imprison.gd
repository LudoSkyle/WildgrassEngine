## Imprison's (design 41, batch 19), as the reference's: its holder's foes
## on the field can't use a move it knows, Struggle left aside: "{pokemon}
## can't use its sealed {move}!" (19:589), chosen or used anyway (asked of
## the foes' effects: `on_move_prevention_foe`). Gone when its holder
## leaves.
extends WgBattleEffect


func _init() -> void:
	name = &"imprison"


func on_move_disabled_check(
	battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if not seals(battle, user, move):
		return []
	return [_words(user, move)]


func on_move_prevention_foe(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if not seals(battle, user, move):
		return &""
	battle.events.append(_words(user, move))
	return PREVENT


## True if it keeps `user` from `move`: a foe of its holder, a move its
## holder knows (never Struggle).
func seals(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if user not in battle.foes_of(holder):
		return false
	return holder.moves.any(func(slot: WgMoveSlot) -> bool: return slot.move == move.id)


func _words(user: WgBattler, move: WgMove) -> WgBattleEvent:
	return WgBattleEvent.message(
		user.key("wg.battle.imprison.refused"), {"pokemon": user.name(), "move": move.name}, user
	)
