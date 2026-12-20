## Kee and Maranga Berry (held items, batch 2), as the reference's: a blow
## of a move on its standing holder makes it eat the berry, used up
## whatever the move, unless the user's Sheer Force takes the move's added
## effect off; then, for a physical move (Kee) or a special one (Maranga),
## its Defense or Special Defense a stage up, two with Ripen. A foe with
## Unnerve or As One keeps it uneaten. Eaten through Pluck, Bug Bite or
## Fling, it raises nothing.
##
## Why: Better than the reference: its Harvest eats a Kee or Maranga Berry
## at once, for nothing, a slip; the berry waits for a blow.
extends "res://addons/wildgrass/battle/items/berry.gd"

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The category of move each answers.
const CATEGORIES: Dictionary[StringName, WgMove.Category] = {
	&"kee_berry": WgMove.Category.PHYSICAL,
	&"maranga_berry": WgMove.Category.SPECIAL,
}
## The stat each raises.
const STATS: Dictionary[StringName, StringName] = {
	&"kee_berry": &"defense",
	&"maranga_berry": &"special_defense",
}


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or not holder.is_alive():
		return
	if (
		launcher.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(launcher, move)
	):
		return
	var berry := _BattleBag.item_of(battle, name)
	if berry == null or is_unnerved(battle):
		return
	_Items.use_up(battle, holder)
	tell_eaten(battle, berry)
	if move.category != CATEGORIES.get(name):
		return
	var stages := 2 if holder.ability == &"ripen" else 1
	_BattleStatuses.change_stage(battle, holder, STATS[name], stages, launcher, move)


## Eaten another way: nothing, as the reference's.
func eaten_by_force(_battle: WgBattle) -> bool:
	return true
