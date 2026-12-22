## `rising_voltage`: `basic`, twice its power on a target an Electric
## Terrain reaches.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return (
		battle.terrain != null
		and battle.terrain.name == &"electric_terrain"
		and _BattleField.on_terrain(battle, target)
	)
