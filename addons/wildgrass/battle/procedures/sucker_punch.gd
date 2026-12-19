## `sucker_punch` (design 41, batch 10): `basic`; "But it failed!" before
## any target is asked when each target is yet to act and plans no
## damaging move (a status move, a switch, nothing), as the reference's:
## Me First counts as damaging, a target that already acted lets it hit.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(_waits_without_blow.bind(user)):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


## True if `target` acts after `user` (or not at all this turn) and plans
## no damaging move.
static func _waits_without_blow(target: WgBattler, user: WgBattler) -> bool:
	var after := target.attack_order >= 0 and user.attack_order > target.attack_order
	var planned := target.planned_move
	return (
		not after
		and (
			planned == null
			or (planned.id != &"me_first" and planned.category == WgMove.Category.STATUS)
		)
	)
