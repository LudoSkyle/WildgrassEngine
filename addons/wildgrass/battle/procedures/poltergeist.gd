## `poltergeist`: `basic`; "But it failed!" when no target holds an item that
## works (`active_item()`); else, once it reached them, "{pokemon} is about
## to be attacked by its {item}!".
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(func(target: WgBattler) -> bool: return target.active_item(battle).is_empty()):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func on_reached(
	battle: WgBattle, _user: WgBattler, _move: WgMove, reached: Array[WgBattler]
) -> void:
	for target in reached:
		var held := target.active_item(battle)
		if held.is_empty():
			continue
		var item := _BattleBag.item_of(battle, held)
		var name_of := item.name if item != null else String(held)
		battle.say("wg.battle.poltergeist", {"pokemon": target.name(), "item": name_of}, target)
