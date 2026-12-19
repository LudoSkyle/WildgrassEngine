## `foul_play` (design 41, batch 9): `basic`, its damage from the target's
## Attack and its stages, as the reference's; a critical hit leaves those
## stages out, raised or lowered (`attacker` of `damage()`). The user's
## own effects still change that Attack.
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
		target
	)
