## `flail` (feature 33): `basic`, Flail's and Reversal's power by its
## user's HP in 48ths of its max HP, rounded down, as the main games: 33 or
## more 20, 17 40, 10 80, 5 100, 2 150, else 200 (the reference: above 70 %
## 20, 35 % 40, 20 % 80, 10 % 100, 4 % 150).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _FORTY_EIGHTHS: Array[int] = [33, 17, 10, 5, 2]
const _POWERS: Array[int] = [20, 40, 80, 100, 150, 200]


func power_of(_battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	@warning_ignore("integer_division")
	var part := 48 * user.hp / maxi(user.max_hp, 1)
	for index in _FORTY_EIGHTHS.size():
		if part >= _FORTY_EIGHTHS[index]:
			return _POWERS[index]
	return _POWERS[-1]
