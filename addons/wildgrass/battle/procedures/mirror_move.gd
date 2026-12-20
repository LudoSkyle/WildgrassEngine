## `mirror_move` (feature 33, step 5c): uses another move, saying "{pokemon}
## used …!" again, as any move calling another (`call_move()` of
## `calling.gd`): without its PP, without being stopped again, at a target
## drawn; it goes in the user's history before this one. Mirror Move: its target's last
## move tried, this turn or the last, if `mirrorable`. Copycat: the last
## move tried in the battle by a Pokémon on the field, its user's own
## included, as the main games (a move called by another, the one
## called), unless in the `battle` config's `calling.copycat_excluded`. None: "But
## it failed!".
extends WgMoveProcedure

const _Calling := preload("res://addons/wildgrass/battle/procedures/calling.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var copied := copied_move(battle, user, move, targets)
	if copied == null:
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	_Calling.call_move(battle, user, copied)
	return true


## The move it uses; null if none.
func copied_move(
	battle: WgBattle, _user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> WgMove:
	if move.id == &"copycat":
		var last := _last_in_battle(battle)
		var found := last.get("move") as WgMove
		return (
			found
			if found != null and not String(found.id) in battle.config.calling.copycat_excluded
			else null
		)
	if targets.is_empty():
		return null
	var tried := targets[0].last_used()
	var mirrored := tried.get("move") as WgMove
	if mirrored == null or int(tried["turn"]) < battle.turn - 1:
		return null
	return mirrored if &"mirrorable" in mirrored.flags else null


## The last move tried by a Pokémon on the field, its user included: the
## latest remembered (`order`).
static func _last_in_battle(battle: WgBattle) -> Dictionary:
	var last := {}
	for other in battle.fighting():
		var tried := _last_tried(other)
		if (
			not tried.is_empty()
			and (last.is_empty() or int(tried.get("order", 0)) > int(last.get("order", 0)))
		):
			last = tried
	return last


## `battler`'s last move tried: the one it called, if a move calling
## another (Metronome, Mirror Move…) called one that turn (remembered just
## before it, `called`).
static func _last_tried(battler: WgBattler) -> Dictionary:
	var tried := battler.last_used()
	var size := battler.history.size()
	if size < 2:
		return tried
	var called: Dictionary = battler.history[size - 2]
	return (
		called
		if called.get("called", false) and int(called["turn"]) == int(tried["turn"])
		else tried
	)
