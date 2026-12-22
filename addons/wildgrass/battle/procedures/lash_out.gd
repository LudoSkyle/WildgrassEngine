## `lash_out`: `basic`, twice its power when a stat of its user fell this
## turn.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(battle: WgBattle, user: WgBattler, _target: WgBattler) -> bool:
	return user.lowered_on == battle.turn
