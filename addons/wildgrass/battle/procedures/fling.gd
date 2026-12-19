## `fling` (design 41, batch 13): Fling, as the reference's: `basic`, of
## the power of its user's held item (`fling_power` of its data); "But it
## failed!" holding none of a power. The item held is read, so Klutz,
## Embargo and Magic Room don't stop it, as the reference's. A blow that
## lands throws the item away (`use_up()`), then, sure, it acts on each
## target still standing: a status of the `battle` config's
## `fling_statuses` (Flame Orb, King's Rock…) given with all its tests; a
## berry eaten (`eat()` of `battle_items.gd`); else its own throw
## (`on_flung()`: White Herb, Mental Herb). A berry thrown counts as eaten
## by its user (Belch).
##
## Why: Better than the reference: a berry thrown acts on the target, as
## Poképédia and the Pokémon fandom wiki say (the reference's does
## nothing); and Flame Orb, Toxic Orb and Poison Barb give their status
## by the main games' rules of the statuses (the reference overwrites the
## target's status and ignores its immunities for those three).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")

## The item thrown by the use under way.
var _thrown: StringName = &""


func _init() -> void:
	sure_effect = true


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return power_held(battle, user) > 0 and super(battle, user, move)


func power_of(battle: WgBattle, user: WgBattler, _target: WgBattler, move: WgMove) -> int:
	var power := power_held(battle, user)
	return power if power > 0 else move.power


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	_thrown = user.held_item
	if not super(battle, user, move, targets):
		return false
	var item := _BattleBag.item_of(battle, _thrown)
	if item != null and item.data.has("berry"):
		user.ate_berry = true
	_BattleItems.use_up(battle, user)
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var item := _BattleBag.item_of(battle, _thrown)
	var status := StringName(str(battle.config.fling_statuses.get(String(_thrown), "")))
	for target in targets:
		if not target.is_alive():
			continue
		if not status.is_empty():
			_BattleStatuses.give_status(battle, target, status, user, move)
		elif item != null and item.data.has("berry"):
			_BattleItems.eat(battle, target, item)
		else:
			var thrown := _BattleField.item_effect_for(battle, _thrown, target)
			if thrown != null:
				thrown.on_flung(battle)
	return true


## The power `user`'s held item gives Fling (`fling_power` of its data);
## 0 holding none, or one of none.
static func power_held(battle: WgBattle, user: WgBattler) -> int:
	var item := _BattleBag.item_of(battle, user.held_item)
	return int(item.data.get("fling_power", 0)) if item != null else 0
