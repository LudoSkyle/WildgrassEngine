## `super_duper_effective` (Collision Course, Electro Drift): `basic`, its
## damage × 5461 / 4096 (about a third more) when it is super effective.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const FACTOR := 5461.0 / 4096.0


func damage_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove, critical: bool
) -> int:
	var damage := super(battle, user, target, move, critical)
	if effectiveness_of(battle, user, target, move) > 1.0:
		return floori(damage * FACTOR)
	return damage
