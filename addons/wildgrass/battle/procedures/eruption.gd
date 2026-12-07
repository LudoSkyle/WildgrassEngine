## `eruption` (feature 33): `basic`, its power times its user's HP share,
## rounded down, at least 1 (the reference keeps the fraction).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	@warning_ignore("integer_division")
	return maxi(super(battle, user, target, move) * user.hp / maxi(user.max_hp, 1), 1)
