## Simple (design 41, batch 37), as the reference's: every change of the
## holder's stages doubled, its own moves' too: its banner, then the
## doubled change's words; unless its launcher breaks the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_stat_change(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	stages: int,
	launcher: WgBattler,
	_move: WgMove
) -> int:
	if target != holder or _BattleAbilities.breaks_the_mold(battle, launcher, holder):
		return stages
	show_banner(battle)
	return stages * 2
