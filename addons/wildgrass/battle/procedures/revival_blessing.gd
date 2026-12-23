## `revival_blessing` (spec MOV-445), as the reference's: a fainted Pokémon
## of its user's trainer is back with half its max HP (`battle_revive.gd`):
## the player chooses whom, right after the move; another trainer's is the
## one of the highest level. "But it failed!" with none fainted.
extends WgMoveProcedure

const _BattleRevive := preload("res://addons/wildgrass/battle/battle_revive.gd")


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return super(battle, user, move) and not _BattleRevive.fainted(battle, user).is_empty()


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	_BattleRevive.ask(battle, user)
	return true
