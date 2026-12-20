## Soul-Heart (design 41, batch 39): another Pokémon fainting, of either
## side and for any reason, the battle going on, raises its holder's Sp.
## Atk by one, its banner first; nothing, unsaid, when it couldn't rise
## (`stage_changes()`: not fainted). The reference counts its own
## side's faints by a blow only.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	if fainted == holder or not battle.goes_on():
		return
	if not _BattleStatuses.stage_changes(battle, holder, &"special_attack", 1, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"special_attack", 1, holder)
