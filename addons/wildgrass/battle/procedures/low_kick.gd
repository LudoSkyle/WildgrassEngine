## `low_kick` (feature 33): `basic`, its power by the target's weight: 20
## under 10 kg, then 20 more under 25, 50, 100, 200, and 120 from 200 kg.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _WEIGHTS: Array[float] = [10.0, 25.0, 50.0, 100.0, 200.0]


func power_of(_battle: WgBattle, _user: WgBattler, target: WgBattler, _move: WgMove) -> int:
	var weight := target.weight()
	var index := 0
	while index < _WEIGHTS.size() and weight >= _WEIGHTS[index]:
		index += 1
	return 20 + 20 * index
