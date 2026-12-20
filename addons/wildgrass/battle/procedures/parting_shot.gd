## `parting_shot` (design 41, batch 29): Parting Shot, as the reference's:
## its stages (Attack and Special Attack down one), then its user leaves as
## U-turn's (the player chooses who comes, a trainer's draws one; with no
## one to come, it stays), but only if one of its drops could land on a
## target as it came: none at its bound (at its top with Contrary), none
## kept off (Clear Body, Mist); and not held (Wrap, Mean Look, as a switch
## is: `held()` of `battle_choosing.gd`). Sent back (Magic Coat), its
## drops fall on its user, who still leaves on the same terms.
extends WgMoveProcedure

const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")

## Who used it, sent back or not; null between moves.
var _thrower: WgBattler
## True if one of its drops could land, as its stages came.
var _leaves := false


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	_thrower = user
	var used := super(battle, user, move, targets)
	_thrower = null
	return used


func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	_leaves = targets.any(_lowerable.bind(battle, user, move))
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if not _leaves or _BattleAi.held_unsaid(battle, _thrower):
		return true
	battle.switch_requests.append({"who": _thrower})
	return true


## True if one of `move`'s stages would change `target` (`stage_changes()`
## of `battle_statuses.gd`).
static func _lowerable(target: WgBattler, battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	for change: Dictionary in move.stat_changes:
		if _BattleStatuses.stage_changes(
			battle,
			target,
			StringName(str(change.get("stat", ""))),
			int(change.get("stages", 0)),
			user,
			move
		):
			return true
	return false
