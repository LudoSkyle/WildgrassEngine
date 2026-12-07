## Frisk (feature 33, step 6c), as the reference's: on entering, the first
## foe holding an item: its banner and "{pokemon} frisked {target} and
## found its {item}!" (19:439). One foe only, doubles too.
extends WgAbilityEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	for foe in battle.foes_of(holder):
		if not foe.held_item.is_empty():
			show_banner(battle)
			var values := {
				"pokemon": holder.name(),
				"target": foe.name(),
				"item": _Items.item_name(battle, foe.held_item),
			}
			battle.say("wg.battle.frisked", values, holder)
			return
