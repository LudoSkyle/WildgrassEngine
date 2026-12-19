## `hex` (design 41, batch 2): twice the power on a target with a status;
## its damage twice again on a target of Comatose, as the reference's.
##
## Why: Better than the reference: the main games double its power on a
## status, as two of the three wikis state and none contradicts; the
## reference doubles its damage, a point apart once rounded.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func doubled(_battle: WgBattle, _user: WgBattler, target: WgBattler) -> bool:
	return not target.status.is_empty()


func damage_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove, critical: bool
) -> int:
	var damage := super(battle, user, target, move, critical)
	return damage * 2 if target.ability == &"comatose" else damage
