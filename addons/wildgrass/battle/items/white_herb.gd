## White Herb (feature 33, step 6fc), as the reference's: once an action
## is over, and once a battler came onto the field (an Intimidate as it
## enters: `enter()` of `battle_field.gd`), the holder standing on the
## field with a stage below 0: the item's banner, "{pokemon} returned its
## status to normal using its {item}!" (19:1016-1018), every lowered stage
## back at 0, the herb used up.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


## Thrown by Fling, its holder's lowered stages back to 0, unsaid, as the
## reference's.
func on_flung(_battle: WgBattle) -> void:
	for stat: StringName in holder.stages:
		holder.stages[stat] = maxi(holder.stages[stat], 0)


func on_post_action_event(battle: WgBattle) -> void:
	if not holder.on_field() or not holder.is_alive():
		return
	if not holder.stages.values().any(func(stage: int) -> bool: return stage < 0):
		return
	show_banner(battle)
	battle.say(
		"wg.battle.white_herb",
		{"pokemon": holder.name(), "item": _Items.item_name(battle, name)},
		holder
	)
	for stat: StringName in holder.stages:
		holder.stages[stat] = maxi(holder.stages[stat], 0)
	_Items.use_up(battle, holder)
