## Torment's (design 41, batch 19), as the reference's: its holder can't
## use the move it used last (Struggle left aside) twice in a row, unless
## it came out since, or Instruct has it used. Chosen: "{pokemon} can't use
## the same move twice in a row due to the torment!" (19:580); used anyway,
## "But it failed!". Struggle goes through. Gone when its holder leaves.
extends WgBattleEffect


func _init() -> void:
	name = &"torment"


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or not refuses(move):
		return []
	return [
		WgBattleEvent.message(user.key("wg.battle.torment.refused"), {"pokemon": user.name()}, user)
	]


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if not refuses(move):
		return &""
	battle.say("wg.battle.used", {"pokemon": user.name(), "move": move.name}, user)
	battle.say("wg.battle.failed")
	return PREVENT


## True if its holder may not use `move` now: the last it used since it
## came out, Struggle left aside.
func refuses(move: WgMove) -> bool:
	if holder.effect(&"instruct") != null:
		return false
	for index in range(holder.history.size() - 1, -1, -1):
		var used: Dictionary = holder.history[index]
		var id := (used["move"] as WgMove).id
		if id != &"struggle":
			return id == move.id and int(used["turn"]) >= holder.came_out
	return false
