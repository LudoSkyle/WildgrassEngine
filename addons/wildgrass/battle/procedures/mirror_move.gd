## `mirror_move` (feature 33, step 5c): uses another move, saying "{pokemon}
## used …!" again, without its PP and without being stopped again; it goes
## in the user's history before this one. Mirror Move: its target's last
## move tried, this turn or the last, if `mirrorable`. Copycat: the last
## move tried in the battle by another Pokémon, unless in the `battle`
## config's `copycat_excluded`. None: "But it failed!".
extends WgMoveProcedure


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var copied := copied_move(battle, user, move, targets)
	if copied == null:
		battle.say("wg.battle.failed")
		return false
	battle.use_move(user, copied, -1, 1 - user.side, 0, false)
	return true


## The move it uses; null if none.
func copied_move(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> WgMove:
	if move.id == &"copycat":
		var last := _last_in_battle(battle, user)
		var found := last.get("move") as WgMove
		return (
			found
			if found != null and not String(found.id) in battle.config.copycat_excluded
			else null
		)
	if targets.is_empty():
		return null
	var tried := targets[0].last_used()
	var mirrored := tried.get("move") as WgMove
	if mirrored == null or int(tried["turn"]) < battle.turn - 1:
		return null
	return mirrored if &"mirrorable" in mirrored.flags else null


## The last move tried by another Pokémon on the field, the latest turn's.
static func _last_in_battle(battle: WgBattle, user: WgBattler) -> Dictionary:
	var last := {}
	for other in battle.fighting():
		if other == user or not other.is_alive():
			continue
		var tried := other.last_used()
		if not tried.is_empty() and (last.is_empty() or int(tried["turn"]) > int(last["turn"])):
			last = tried
	return last
