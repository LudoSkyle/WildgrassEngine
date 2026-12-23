## `genies_storm` (Bleakwind, Wildbolt and Sandsear Storm): `basic`, but it
## can't miss in rain.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func chance_of_hit(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> float:
	if _BattleField.weather_felt(battle, target) == &"rain":
		return -1.0
	return super(battle, user, target, move)
