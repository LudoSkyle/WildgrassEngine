## `recycle` (design 41, batch 13): Recycle, as the reference's: its user
## holds again the item it lost last (`used_up_item`: eaten, thrown,
## given, knocked off), unsaid, and keeps it after the battle; "But it
## failed!" with none.
##
## Why: Better than the reference: a gem used up comes back too, as
## Poképédia and the Pokémon fandom wiki say of any item used up (the
## reference's Recycle works on it but brings nothing back).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")


func _init() -> void:
	sure_effect = true


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return not user.used_up_item.is_empty() and super(battle, user, move)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var item := target.used_up_item
		_BattleItems.change_item(battle, target, item, user, move)
		target.kept_item = item
	return true
