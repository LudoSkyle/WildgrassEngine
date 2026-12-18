## `pluck` (feature 33, step 5f): Pluck, Bug Bite; `basic`, then, once it
## has hit, the user eats its target's berry, "{pokemon} stole and ate its
## target's {item}!": the berry's use (as the bag's in a battle) on the
## user, forced as the reference's; the target loses it for good
## (`use_up()`, if it was its own). A healing berry acts by its own rule
## on the user (`eaten_by_force()`: its heal whatever the HP, its flavor,
## the user's Ripen); a berry whose use asks for a move (Leppa) restores
## the user's move `battle_items.gd`'s `eat()` picks (design 39); the
## user's Cheek Pouch heals it once. A user knocked out
## by the blow (Rough Skin) eats nothing, as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if not user.is_alive():
		return true
	for target in targets:
		var berry := _BattleBag.item_of(battle, target.held_item)
		if (
			berry == null
			or not berry.data.has("berry")
			or not _Items.can_lose(battle, target, user)
		):
			continue
		battle.say("wg.battle.ate_berry", {"pokemon": user.name(), "item": berry.name}, user)
		_Items.eat(battle, user, berry)
		_Items.use_up(battle, target, user, move)
	return true
