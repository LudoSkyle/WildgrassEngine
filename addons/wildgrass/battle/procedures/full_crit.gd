## `full_crit` (feature 33): `basic`, always a critical hit.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func is_critical(_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove) -> bool:
	return true
