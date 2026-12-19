## `psywave` (design 41, batch 7): `fixed_damage`, its damage its user's
## level × 51 to 150 %, drawn, rounded down (`damage_for()`); 0 at level 1
## on a low draw, as the reference's (no floor of 1).
extends "res://addons/wildgrass/battle/procedures/fixed_damage.gd"


func damage_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove, _critical: bool
) -> int:
	return fixed(battle, user, target, move)


func fixed(battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return damage_for(user.level, battle.random.randi_range(1, 100))


## Its damage from a user of `level` on a draw `roll` of 1 to 100.
static func damage_for(level: int, roll: int) -> int:
	@warning_ignore("integer_division")
	return level * (roll + 50) / 100
