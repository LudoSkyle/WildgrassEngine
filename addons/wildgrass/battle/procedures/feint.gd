## `feint` (design 41, batch 11): Feint, as the reference's, and Hyperspace
## Hole: `basic`, through every protection (`goes_past_protection`); then,
## sure, each target loses its protection for the rest of the turn, Quick
## Guard and Wide Guard too, and its Crafty Shield (design 41, batch 26),
## "{pokemon} fell for the feint!" (19:526). Feint's power is 50 on a
## target that protected itself this turn (a move of `protect`'s that
## worked: Protect, Detect, Endure…, or Crafty Shield), as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Protect := preload("res://addons/wildgrass/battle/effects/protect.gd")
## Feint's power on a target that protected itself this turn.
const RAISED_POWER := 50
## The procedures of the moves raising its power, used this turn.
const PROTECTING: Array[StringName] = [&"protect", &"crafty_shield"]


func _init() -> void:
	sure_effect = true
	goes_past_protection = true


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	if move.effect == &"feint" and protected_this_turn(battle, target):
		return RAISED_POWER
	return super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var shield := target.effect(&"protect") as _Protect
		var crafty := target.effect(&"crafty_shield")
		if crafty != null:
			crafty.kill()
		if (shield != null and shield.lift(true)) or crafty != null:
			battle.say("wg.battle.fell_for_feint", {"pokemon": target.name()}, target)
	return true


## True if `target`'s last use that worked was a move of `protect`'s or
## Crafty Shield, this turn.
static func protected_this_turn(battle: WgBattle, target: WgBattler) -> bool:
	for index in range(target.history.size() - 1, -1, -1):
		var used: Dictionary = target.history[index]
		if not used["success"]:
			continue
		return int(used["turn"]) == battle.turn and (used["move"] as WgMove).effect in PROTECTING
	return false
