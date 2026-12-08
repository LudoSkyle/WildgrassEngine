## Quick Claw (feature 33, step 6fc), as the main games: each turn, the
## holder's move goes first in its priority 2 times in 10, drawn as the
## turn's actions are sorted; "{pokemon}'s {item} let it move first!"
## (19:1031-1033) just before its action. The reference draws for one
## battler at most, never the fastest, and says it as the turn starts.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_speed_bypass_check(
	battle: WgBattle, user: WgBattler, _move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or battle.random.randi_range(0, 99) >= 20:
		return []
	var words := WgBattleEvent.message(
		holder.key("wg.battle.quick_claw"),
		{"pokemon": holder.name(), "item": _Items.item_name(battle, name)},
		holder
	)
	return [words]
