## `thunder` and `hurricane` (feature 33, step 6b): `basic`, but it can't
## miss in rain and has 50 accuracy in harsh sunlight, as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## Its accuracy in harsh sunlight.
const SUNNY_ACCURACY := 50


func chance_of_hit(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> float:
	var weather := _BattleField.weather_felt(battle, target)
	if weather == &"rain":
		return -1.0
	var chance := super(battle, user, target, move)
	if weather == &"sunny" and chance >= 0.0 and move.accuracy > 0:
		return chance * SUNNY_ACCURACY / move.accuracy
	return chance
