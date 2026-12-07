## `hp_eq_level` (feature 33): `fixed_damage`, its damage its user's level
## (Night Shade, Seismic Toss).
extends "res://addons/wildgrass/battle/procedures/fixed_damage.gd"


func fixed(_battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return user.level
