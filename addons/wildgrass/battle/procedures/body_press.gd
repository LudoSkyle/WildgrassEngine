## `body_press`: `basic`, its damage from its user's Defense and that
## stat's stages; a critical hit leaves them out when lowered. What changes
## its user's Attack (Choice Band, a burn) still does (`attacking` of
## `damage()`).
##
## Why: Better than the reference: its critical hit leaves the raised
## stages out too, and may hurt less than a plain one.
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
		&"",
		true,
		type_factors_of(battle, user, target, move),
		null,
		&"defense"
	)
