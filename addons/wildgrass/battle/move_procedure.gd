## What a move does once used (feature 33), as the reference's procedure:
## each target's immunity, then accuracy, then its chain (damage, the added
## effect's draw, statuses, stages, its own effect), any link stopping the
## rest. `WgMove.effect` names it, the reference's names without `s_`.
##
## This one is the reference's `stat` and `status` (one procedure): no
## damage, the move's statuses and stages on its targets, always.
class_name WgMoveProcedure
extends RefCounted

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> void:
	var reached: Array[WgBattler] = []
	for target in targets:
		if (
			target != user
			and move.category != WgMove.Category.STATUS
			and _BattleFormulas.type_factor(battle, move.type, target) == 0.0
		):
			battle.say("wg.battle.no_effect", {"pokemon": target.name()}, target)
		elif not _BattleFormulas.hits(battle, user, target, move):
			battle.say("wg.battle.avoided", {"pokemon": target.name()}, target)
		else:
			reached.append(target)
	if reached.is_empty():
		return
	if (
		deal_damage(battle, user, move, reached)
		and effect_working(battle, user, move, reached)
		and deal_status(battle, user, move, reached)
		and deal_stats(battle, user, move, reached)
	):
		deal_effect(battle, user, move, reached)


## Its damage; false stops the chain.
func deal_damage(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


## Whether its added effect happens.
func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


## Its status, one of the move's `statuses`: the first whose `chance` is
## above a draw of 0 to 99 less the chances before it, else the first, as
## the reference's (Tri Attack's third each).
func deal_status(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.statuses.is_empty():
		return true
	var roll := battle.random.randi_range(0, 99)
	var picked: Dictionary = move.statuses[0]
	for given: Dictionary in move.statuses:
		if int(given.get("chance", 0)) > roll:
			picked = given
			break
		roll -= int(given.get("chance", 0))
	for target in status_targets(user, targets):
		_BattleStatuses.give_status(
			battle, target, StringName(str(picked.get("status", ""))), user, move
		)
	return true


## Its stages, each of the move's `stat_changes`.
func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	for change: Dictionary in move.stat_changes:
		for target in stat_targets(user, targets):
			_BattleStatuses.change_stage(
				battle,
				target,
				StringName(str(change.get("stat", ""))),
				int(change.get("stages", 0)),
				user,
				move
			)
	return true


## What it does of its own.
func deal_effect(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


## Who gets its status.
func status_targets(_user: WgBattler, targets: Array[WgBattler]) -> Array[WgBattler]:
	return targets


## Who gets its stages.
func stat_targets(_user: WgBattler, targets: Array[WgBattler]) -> Array[WgBattler]:
	return targets
