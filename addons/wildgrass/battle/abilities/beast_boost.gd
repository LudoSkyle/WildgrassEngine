## Beast Boost (design 41, batch 39), as the reference's: its holder's
## move fainting another, the holder standing and the battle going on, its
## highest stat (`basis()`, no stages; Attack, Defense, Sp. Atk, Sp. Def,
## Speed first on a tie) rises by one, its banner first; nothing, unsaid,
## when it couldn't rise (`stage_changes()`).
extends WgAbilityEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The stats read, in the order a tie goes by.
const READ: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]


func on_post_damage_death(
	battle: WgBattle, _target: WgBattler, _lost: int, launcher: WgBattler, _move: WgMove
) -> void:
	if launcher != holder or not battle.goes_on():
		return
	var best := READ[0]
	for stat in READ:
		if holder.basis(stat) > holder.basis(best):
			best = stat
	if not _BattleStatuses.stage_changes(battle, holder, best, 1, holder):
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, best, 1, holder)
