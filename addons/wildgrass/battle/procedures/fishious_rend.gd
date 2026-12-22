## `fishious_rend` (Bolt Beak too): `basic`, twice its power on a target
## that has not acted this turn, one sent out this turn included.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return not target.acted
