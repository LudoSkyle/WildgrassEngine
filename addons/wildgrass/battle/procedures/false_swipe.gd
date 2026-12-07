## `false_swipe` (feature 33): `basic`, but it leaves the target 1 HP.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func damage_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove, critical: bool
) -> int:
	return mini(super(battle, user, target, move, critical), target.hp - 1)
