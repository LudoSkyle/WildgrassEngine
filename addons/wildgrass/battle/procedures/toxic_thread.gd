## `toxic_thread` (Toxic Thread, design 41, batch 24), as the reference's:
## "But it failed!" on a target whose stages it can't lower nor whose
## status it can give (`stage_changes()`, `status_works()` of
## `battle_statuses.gd`), kept off; else its stages and status.
extends WgMoveProcedure


func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	if not lowers(battle, user, target, move) and not poisons(battle, user, target, move):
		battle.say("wg.battle.failed")
		return &"blocked"
	return super(battle, user, target, move)


## True if one of `move`'s stages would change on `target`.
static func lowers(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	for change: Dictionary in move.stat_changes:
		var stages := int(change.get("stages", 0))
		var stat := StringName(str(change.get("stat", "")))
		if _BattleStatuses.stage_changes(battle, target, stat, stages, user, move):
			return true
	return false


## True if one of `move`'s statuses would be given to `target`.
static func poisons(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	for given: Dictionary in move.statuses:
		var status := StringName(str(given.get("status", "")))
		if _BattleStatuses.status_works(battle, target, status, user, move):
			return true
	return false
