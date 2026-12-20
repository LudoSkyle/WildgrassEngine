## Harvest (design 41, batch 41), as the reference's: at the end of a turn,
## its holder standing, holding nothing, its last item used up a berry
## (`used_up_item`), a draw of one in two, or the sun: its banner, the
## berry held again (kept after the battle), "{pokemon} harvested one
## {item}!" (19:475), then the berry's own check (`harvested()`: a healing
## berry eaten if its holder is low enough).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or not holder.held_item.is_empty():
		return
	var berry := _BattleBag.item_of(battle, holder.used_up_item)
	if berry == null or not berry.data.has("berry"):
		return
	# Drawn first, sun or not, as the reference's.
	var drawn := _BattleFormulas.chance(battle, 50.0)
	if not drawn and _BattleAbilities.weather_of(self) != &"sunny":
		return
	show_banner(battle)
	_BattleItems.change_item(battle, holder, berry.id, null, null)
	holder.kept_item = berry.id
	battle.say("wg.battle.harvested", {"pokemon": holder.name(), "item": berry.name}, holder)
	var effect := _BattleField.item_of(battle, holder)
	if effect != null:
		effect.harvested(battle)
