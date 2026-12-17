## `psyshock` (feature 33): a special move that hits the target's Defense.
## The reference makes it physical to do so: a burn halves it, and Reflect
## counts instead of Light Screen.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func damage_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove, critical: bool
) -> int:
	return _BattleFormulas.damage(
		battle,
		user,
		target,
		move,
		critical,
		power_of(battle, user, target, move),
		&"defense",
		true,
		type_factors_of(battle, user, target, move)
	)
