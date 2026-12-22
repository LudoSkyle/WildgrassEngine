## `low_kick` (feature 33): `basic`, its power by the target's weight: 20
## under 10 kg, then 20 more under 25, 50, 100, 200, and 120 from 200 kg.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _WEIGHTS: Array[float] = [10.0, 25.0, 50.0, 100.0, 200.0]


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, _move: WgMove) -> int:
	var felt := not _BattleAbilities.breaks_the_mold(battle, user, target)
	var weight := _Items.weight_of(battle, target, felt)
	var index := 0
	while index < _WEIGHTS.size() and weight >= _WEIGHTS[index]:
		index += 1
	return 20 + 20 * index
