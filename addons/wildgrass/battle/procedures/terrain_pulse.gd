## `terrain_pulse`: `basic`, of the terrain's type (`TYPES`), played as a
## copy of the move, its user grounded or not, as the reference's; twice its
## power when the terrain reaches its user.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## Its type on each terrain.
const TYPES: Dictionary[StringName, StringName] = {
	&"electric_terrain": &"electric",
	&"grassy_terrain": &"grass",
	&"misty_terrain": &"fairy",
	&"psychic_terrain": &"psychic",
}


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	if battle.terrain == null or not TYPES.has(battle.terrain.name):
		return super(battle, user, move)
	var played := move.duplicate() as WgMove
	played.type = TYPES[battle.terrain.name]
	return played


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	var doubled := battle.terrain != null and _BattleField.on_terrain(battle, user)
	return power * 2 if doubled else power
