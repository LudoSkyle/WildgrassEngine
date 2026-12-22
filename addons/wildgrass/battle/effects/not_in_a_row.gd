## Gigaton Hammer's: its holder can't choose a move of that procedure when it
## is the last it used since it came out: "{pokemon} cannot use {move}!".
## Gone when its holder leaves.
extends WgBattleEffect


func _init() -> void:
	name = &"not_in_a_row"


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or move.effect != &"gigaton_hammer":
		return []
	var last := holder.last_used()
	if last.is_empty() or int(last["turn"]) < holder.came_out:
		return []
	if (last["move"] as WgMove).id != move.id:
		return []
	var values := {"pokemon": user.name(), "move": move.name}
	return [WgBattleEvent.message(user.key("wg.battle.cannot_use"), values, user)]
