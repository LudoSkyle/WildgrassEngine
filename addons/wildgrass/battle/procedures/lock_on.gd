## `lock_on` (design 39): Lock-On and Mind Reader, as the reference's: its
## user takes aim at its target (`effects/lock_on.gd`), "{pokemon} took
## aim at {target}!". It doesn't affect a target its user aims at already,
## nor, as any status move, a Dark type when its user has Prankster.
extends WgMoveProcedure


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return aims(user, target) or super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		user.add_effect(_LockOn.new(target))
		battle.say(
			at_target("wg.battle.lock_on", target),
			{"pokemon": user.name(), "target": target.name()},
			user
		)
	return true
