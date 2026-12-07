## `flail` (feature 33): `basic`, its power by its user's HP share: above
## 70 % 20, 35 % 40, 20 % 80, 10 % 100, 4 % 150, else 200 (the
## reference's).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _SHARES: Array[float] = [0.7, 0.35, 0.2, 0.1, 0.04]
const _POWERS: Array[int] = [20, 40, 80, 100, 150, 200]


func power_of(_battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	var share := float(user.hp) / maxi(user.max_hp, 1)
	for index in _SHARES.size():
		if share > _SHARES[index]:
			return _POWERS[index]
	return _POWERS[-1]
