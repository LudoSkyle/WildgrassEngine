## Power Herb (feature 33), as the reference's: its holder's two-turn move,
## charged, hits at once (`on_two_turn_shortcut`, asked of the user's
## effects only): "{pokemon} became fully
## charged due to its {item}!" (19:1028), the herb used up. Sky Drop never
## asks it (`procedures/sky_drop.gd` charges its own way), nor Solar Beam
## in harsh sunlight.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_two_turn_shortcut(battle: WgBattle, _user: WgBattler, _move: WgMove) -> bool:
	battle.say(
		"wg.battle.power_herb",
		{"pokemon": holder.name(), "item": _Items.item_name(battle, name)},
		holder
	)
	_Items.use_up(battle, holder)
	return true
