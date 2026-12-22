## `terrain_boosting`: `basic`, 1.5 times its power while its terrain is on
## (`TERRAINS`: Psyblade's Electric Terrain), its user grounded or not, as
## the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const TERRAINS: Dictionary[StringName, StringName] = {&"psyblade": &"electric_terrain"}


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	if battle.terrain != null and battle.terrain.name == TERRAINS.get(move.id, &""):
		return floori(power * 1.5)
	return power
