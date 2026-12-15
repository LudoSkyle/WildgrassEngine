## Heal Block (design 39, batch 1; the move Heal Block gives it), as the
## reference's: for 5 turns, counted at the end of each turn, its holder
## heals nothing (`_BattleHealth.can_heal()`), and its moves flagged `heal`
## (Recover, the drains…) are refused: chosen or used, "{pokemon} can't
## use {move} because of Heal Block!" (19:893). As it ends, "{pokemon}'s
## Heal Block wore off!" (19:887). Gone when the holder leaves.
extends WgBattleEffect

## Its turns, renewed by a second Heal Block.
const TURNS := 5


func _init() -> void:
	name = &"heal_block"
	counter = TURNS


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or not &"heal" in move.flags:
		return []
	return [_words(move)]


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if user != holder or not &"heal" in move.flags:
		return &""
	battle.events.append(_words(move))
	return PREVENT


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.heal_block_ended", {"pokemon": holder.name()}, holder)


func _words(move: WgMove) -> WgBattleEvent:
	return WgBattleEvent.message(
		holder.key("wg.battle.heal_move_blocked"),
		{"pokemon": holder.name(), "move": move.name},
		holder
	)
