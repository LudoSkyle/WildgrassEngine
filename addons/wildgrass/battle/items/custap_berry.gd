## Custap Berry (held items, batch 2), as the reference's: as a turn's
## actions are sorted, a holder about to use a move at a quarter of its max
## HP or less (a half with Gluttony), standing, eats it: used up there,
## then its move goes first in its priority, "{pokemon}'s {item} let it
## move first!" (19:1031, Quick Claw's words) just before its action. A
## foe with Unnerve or As One keeps it uneaten. Eaten through Pluck, Bug
## Bite or Fling, it does nothing; Harvest leaves it till then.
extends "res://addons/wildgrass/battle/items/berry.gd"

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_speed_bypass_check(
	battle: WgBattle, user: WgBattler, _move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or not holder.is_alive():
		return []
	if float(holder.hp) / holder.max_hp > trigger() or is_unnerved(battle):
		return []
	var berry := _BattleBag.item_of(battle, name)
	if berry == null:
		return []
	var words := WgBattleEvent.message(
		holder.key("wg.battle.quick_claw"), {"pokemon": holder.name(), "item": berry.name}, holder
	)
	_Items.use_up(battle, holder)
	tell_eaten(battle, berry)
	return [words]


## Eaten another way: nothing, as the reference's.
func eaten_by_force(_battle: WgBattle) -> bool:
	return true


## The HP rate at or below which it is eaten.
func trigger() -> float:
	return 0.5 if holder.ability == &"gluttony" else 0.25
