## The moves that hit twice as hard on a status, then cure it (design 41,
## batch 2), as the reference's `HitThenCureStatus`: `power_doubled`, its
## effect sure (no draw), then each target still passing `doubled()` cured,
## said ("… was cured of paralysis.", "… woke up!"). A target whose doll
## took the blow is not cured. Smelling Salts and Wake-Up Slap extend it.
extends "res://addons/wildgrass/battle/procedures/power_doubled.gd"


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if doubled(battle, user, target):
			battle.cure(target, true)
	return true
