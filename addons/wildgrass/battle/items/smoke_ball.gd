## Smoke Ball (held items, batch 4), as the reference's: its holder always
## runs away from a wild battle, "{pokemon} fled using its {item}!"
## (19:1010), no banner; a trainer's battle still refuses it.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_flee_passthrough(battle: WgBattle, battler: WgBattler) -> bool:
	if battler != holder:
		return false
	var words := {"pokemon": holder.name(), "item": _Items.item_name(battle, name)}
	battle.say("wg.battle.smoke_ball", words, holder)
	return true
