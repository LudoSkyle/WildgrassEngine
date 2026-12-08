## `pluck` (feature 33, step 5f): Pluck, Bug Bite; `basic`, then, once it
## has hit, the user eats its target's berry, "{pokemon} stole and ate its
## target's {item}!": the berry's use (as the bag's in a battle) on the
## user, forced as the reference's; the target loses it for good. A berry
## whose use asks for a move (Leppa) is only eaten, no move chosen
## (step 6).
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
	for target in targets:
		var berry := _BattleBag.item_of(battle, target.held_item)
		if (
			berry == null
			or not berry.data.has("berry")
			or not _Items.can_lose(battle, target, user)
		):
			continue
		battle.say("wg.battle.ate_berry", {"pokemon": user.name(), "item": berry.name}, user)
		_eat(battle, user, berry)
		_Items.change_item(battle, target, &"", user, move)
		target.kept_item = &""
	return true


## The berry's use on `user`, no move chosen.
static func _eat(battle: WgBattle, user: WgBattler, berry: WgItem) -> void:
	var use := battle.procedures.item_use_of(berry.kind)
	if use.is_empty():
		return
	var used: Callable = use["use"]
	used.call(battle, user, berry, -1)
