## `electrify` (design 41, batch 28): Electrify, as the reference's: its
## target's moves turn Electric this turn (`effects/electrify.gd`),
## "{pokemon}'s moves have been electrified!"; "It doesn't affect…" one
## electrified already. "But it failed!" on a target that has moved this
## turn.
## Why: Better than the reference: it fails on a target that has moved, as
## the main games; the reference's electrifies it for nothing.
extends WgMoveProcedure

const _Electrify := preload("res://addons/wildgrass/battle/effects/electrify.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(func(target: WgBattler) -> bool: return moved(user, target)):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return target.effect(&"electrify") != null or super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_Electrify.new())
		battle.say("wg.battle.electrify", {"pokemon": target.name()}, target)
	return true


## True if `target` has moved this turn before `user`.
static func moved(user: WgBattler, target: WgBattler) -> bool:
	return target.attack_order >= 0 and user.attack_order > target.attack_order
