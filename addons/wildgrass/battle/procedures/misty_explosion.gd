## `misty_explosion`: `explosion`, 1.5 times its power on a Misty Terrain,
## its user grounded or not, as the reference's.
extends "res://addons/wildgrass/battle/procedures/explosion.gd"


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	if battle.terrain != null and battle.terrain.name == &"misty_terrain":
		return floori(power * 1.5)
	return power
