## `full_crit` (feature 33): `basic`, always a critical hit, unless an
## effect keeps it off (Shell Armor).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func is_critical(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return not _BattleFormulas.critical_prevented(battle, user, target, move)
