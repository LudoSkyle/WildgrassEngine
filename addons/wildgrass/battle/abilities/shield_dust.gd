## Shield Dust (feature 33, step 6c), as the reference's: a damaging move's
## added effect from another, a status (not confusion: the reference's
## exception) or a stat lowered, keeps off the holder: its banner, no
## words. Unless the move's user breaks the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, launcher: WgBattler, move: WgMove
) -> StringName:
	if status == &"confusion":
		return &""
	return _kept(battle, target, launcher, move)


func on_stat_decrease_prevention(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	_stages: int,
	launcher: WgBattler,
	move: WgMove
) -> StringName:
	return _kept(battle, target, launcher, move)


func _kept(battle: WgBattle, target: WgBattler, launcher: WgBattler, move: WgMove) -> StringName:
	if target != holder or launcher == holder or move == null:
		return &""
	if (
		move.category == WgMove.Category.STATUS
		or _BattleAbilities.breaks_the_mold(battle, launcher, holder)
	):
		return &""
	show_banner(battle)
	return PREVENT
