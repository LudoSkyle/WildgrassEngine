## Jaboca and Rowap Berry (held items, batch 2), as the reference's: a
## blow of another's move on its standing holder makes it eat the berry,
## used up whatever the move; then, for a physical move (Jaboca) or a
## special one (Rowap), the user loses 1/8 of its max HP, at least 1,
## "{pokemon} is hurt!" (19:402), before it may faint. Not a user with
## Magic Guard, as Rocky Helmet. A foe with Unnerve or As One keeps it
## uneaten. Eaten through Pluck, Bug Bite or Fling, it hurts no one.
##
## Why: Better than the reference: its Harvest eats a Jaboca or Rowap
## Berry at once, for nothing, a slip; the berry waits for a blow.
extends "res://addons/wildgrass/battle/items/berry.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The category of move each answers.
const CATEGORIES: Dictionary[StringName, WgMove.Category] = {
	&"jaboca_berry": WgMove.Category.PHYSICAL,
	&"rowap_berry": WgMove.Category.SPECIAL,
}
## The part of the user's max HP it takes.
const PART := 8


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == holder or not holder.is_alive():
		return
	var berry := _BattleBag.item_of(battle, name)
	if berry == null or is_unnerved(battle):
		return
	_Items.use_up(battle, holder)
	tell_eaten(battle, berry)
	if launcher == null or move == null or move.category != CATEGORIES.get(name):
		return
	if not launcher.is_alive() or not _BattleAbilities.hurt_indirectly(launcher):
		return
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(
			launcher.key("wg.battle.is_hurt"), {"pokemon": launcher.name()}, launcher
		)
	]
	@warning_ignore("integer_division")
	battle.hurt(launcher, maxi(launcher.max_hp / PART, 1), &"", said)


## Eaten another way: nothing, as the reference's.
func eaten_by_force(_battle: WgBattle) -> bool:
	return true
