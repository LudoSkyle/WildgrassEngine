## `pursuit` (design 41, batch 15), as the reference's: aimed at a Pokémon
## about to switch out, it goes first, before the switch
## (`mark_pursuits()` of `battle_order.gd`), at twice its power.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	return power * 2 if _BattleOrder.switching(battle, target) else power
