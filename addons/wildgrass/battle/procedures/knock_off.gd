## `knock_off` (design 41, batch 11): Knock Off, as the reference's:
## `basic`, its power ×1.5 (rounded down) on a target whose item it can
## take (`can_lose()` of `battle_items.gd`: not through Sticky Hold nor a
## doll); then, sure, it knocks that item off, "{pokemon} knocked off
## {target}'s {item}!" by the two Pokémon's sides (19:1056 to 19:1062). A
## user knocked out by the target's Rocky Helmet, Rough Skin or Iron Barbs
## knocks nothing off. The item goes back after the battle (`kept_item`).
##
## Why: Better than the reference: its words say each Pokémon's side (the
## reference picks the line by its user's side only).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
## What keeps a user knocked out from knocking the item off.
const STINGING_ABILITIES: Array[StringName] = [&"rough_skin", &"iron_barbs"]
const STINGING_ITEM := &"rocky_helmet"


func _init() -> void:
	sure_effect = true


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	return power * 3 / 2 if _Items.can_lose(battle, target, user) else power


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not _Items.can_lose(battle, target, user):
			continue
		if (
			not user.is_alive()
			and (target.held_item == STINGING_ITEM or target.ability in STINGING_ABILITIES)
		):
			continue
		battle.say(
			at_target("wg.battle.knocked_off", target),
			{
				"pokemon": user.name(),
				"target": target.name(),
				"item": _Items.item_name(battle, target.held_item)
			},
			user
		)
		_Items.change_item(battle, target, &"", user, move)
	return true
