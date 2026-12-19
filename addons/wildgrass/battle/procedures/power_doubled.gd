## The moves whose power doubles on a test of the target or the user
## (design 41, batch 2), as the reference's `real_base_power`: `basic`,
## twice the power when `doubled()` is true. Facade, Brine, Venoshock,
## Hex, Smelling Salts and Wake-Up Slap extend it.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	return power * 2 if doubled(battle, user, target) else power


## True if the power doubles against `target`.
func doubled(_battle: WgBattle, _user: WgBattler, _target: WgBattler) -> bool:
	return false
