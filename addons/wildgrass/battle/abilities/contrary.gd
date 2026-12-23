## Contrary (feature 33, step 6e''b), as the reference's: every change of
## the holder's stages turned, its own moves' too: its banner, then the
## turned change's words; unless its launcher breaks the mold. Turned
## before the bounds and the preventions, as the main games (the
## reference: after them).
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
	return -stages
