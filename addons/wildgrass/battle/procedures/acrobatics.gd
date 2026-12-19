## `acrobatics` (design 41, batch 3), as the reference's: twice the power
## from a user holding nothing, or holding a gem this move is about to use
## up (its effect working and of the move's type): the gem's boost and the
## doubled power both.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Gem := preload("res://addons/wildgrass/battle/items/gem.gd")


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	if user.held_item.is_empty():
		return power * 2
	var item := _BattleField.item_of(battle, user)
	if item is _Gem and _Gem.TYPES.get(item.name) == move.type:
		return power * 2
	return power
