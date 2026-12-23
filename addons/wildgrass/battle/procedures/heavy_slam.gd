## `heavy_slam` (feature 33): `basic`, its power by the target's weight
## over its user's: 40 above a half, 60 above a third, 80 above a quarter,
## 100 above a fifth, else 120. Against a target that used Minimize (its
## `minimize` effect), twice that and it cannot miss.
extends "res://addons/wildgrass/battle/procedures/stomp.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _SHARES: Array[float] = [0.5, 0.3334, 0.25, 0.2]


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, _move: WgMove) -> int:
	var felt := not _BattleAbilities.breaks_the_mold(battle, user, target)
	var share := _Items.weight_of(battle, target, felt) / maxf(_Items.weight_of(battle, user), 0.1)
	var index := 0
	while index < _SHARES.size() and share <= _SHARES[index]:
		index += 1
	return (40 + 20 * index) * (2 if target.effect(&"minimize") != null else 1)
