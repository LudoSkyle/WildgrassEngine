## `trump_card` (design 41, batch 7): `basic`, its power by the PP its
## user's slot has left once this use is paid (`POWERS`: 200 at 0, 80 at
## 1, 60 at 2, 50 at 3), else 40 (called by another move: no slot), as the
## reference's. It cannot miss; a Pokémon out of reach is still out of
## reach.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## Its power at each PP left, from 0.
const POWERS: Array[int] = [200, 80, 60, 50]
## Its power with more PP left, or no slot.
const DEFAULT_POWER := 40


func power_of(_battle: WgBattle, user: WgBattler, _target: WgBattler, move: WgMove) -> int:
	for slot in user.moves:
		if slot.move == move.id:
			return POWERS[slot.pp] if slot.pp < POWERS.size() else DEFAULT_POWER
	return DEFAULT_POWER


func chance_of_hit(_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return -1.0
