## Soul-Heart (design 41, batch 39), as the reference's: another of its
## holder's side fainted by a blow, not its own, the battle going on, the
## holder's Sp. Atk rises by one, its banner first; nothing, unsaid, when it
## couldn't rise (`stage_changes()`). The reference counts its own side's
## faints only.
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func reaches_allies() -> bool:
	return true


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, _move: WgMove
) -> void:
	if target.side != holder.side or target == holder or launcher == target:
		return
	if not battle.goes_on():
		return
	if not _BattleStatuses.stage_changes(battle, holder, &"special_attack", 1, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, &"special_attack", 1, holder)
