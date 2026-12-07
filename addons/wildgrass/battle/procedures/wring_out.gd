## `wring_out` (feature 33): `basic`, its power 120 times the target's HP
## share, rounded down, at least 1 (the reference keeps the fraction).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _MOST := 120


func power_of(_battle: WgBattle, _user: WgBattler, target: WgBattler, _move: WgMove) -> int:
	@warning_ignore("integer_division")
	return maxi(_MOST * target.hp / maxi(target.max_hp, 1), 1)
