## `fixed_damage` (feature 33): `basic`, its damage the `battle` config's
## `fixed_damages` for the move (Sonic Boom 20, Dragon Rage 40), else 1;
## no critical hit, no effectiveness, but a type that does nothing still
## does nothing.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func damage_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove, _critical: bool
) -> int:
	return maxi(fixed(battle, user, target, move), 1)


func is_critical(_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove) -> bool:
	return false


func effectiveness_of(
	_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove
) -> float:
	return 1.0


## Its damage on `target`.
func fixed(battle: WgBattle, _user: WgBattler, _target: WgBattler, move: WgMove) -> int:
	return battle.config.fixed_damages.get(String(move.id), 1)
