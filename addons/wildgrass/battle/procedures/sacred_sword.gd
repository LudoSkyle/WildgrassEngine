## `sacred_sword` (feature 33): `basic`, the target's defense stages and
## evasion left out.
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
		false,
		type_factors_of(battle, user, target, move)
	)


func chance_of_hit(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> float:
	var chance := super(battle, user, target, move)
	if chance < 0.0:
		return chance
	var stage := clampi(
		user.stages.get(&"accuracy", 0), -WgBattler.MOST_STAGE, WgBattler.MOST_STAGE
	)
	return move.accuracy * _BattleFormulas.accuracy_factor(stage)
