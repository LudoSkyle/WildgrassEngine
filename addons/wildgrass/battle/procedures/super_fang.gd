## `super_fang` (feature 33): `fixed_damage`, its damage half the target's
## HP, at least 1.
extends "res://addons/wildgrass/battle/procedures/fixed_damage.gd"


func fixed(_battle: WgBattle, _user: WgBattler, target: WgBattler, _move: WgMove) -> int:
	@warning_ignore("integer_division")
	return target.hp / 2
