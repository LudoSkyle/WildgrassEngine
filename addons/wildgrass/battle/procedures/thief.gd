## `thief` (feature 33, step 5f): Thief, Covet; `basic`, then, once it has
## hit, a user holding nothing and still standing takes its target's item
## (knocked out by its Rocky Helmet: nothing), "{pokemon} stole
## {target}'s {item}!", by the two Pokémon's sides as Bind's words. The
## item goes back after the battle (`kept_item`), but the player's Pokémon
## keeps one taken from a wild Pokémon, as the reference's (`steal()` of
## `battle_items.gd`, Magician's too).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not user.is_alive() or not user.held_item.is_empty():
			continue
		if not _Items.can_lose(battle, target, user):
			continue
		_Items.say_stolen(battle, user, target)
		_Items.steal(battle, user, target, user, move)
	return true
