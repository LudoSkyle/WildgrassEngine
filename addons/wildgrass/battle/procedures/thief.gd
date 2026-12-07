## `thief` (feature 33, step 5f): Thief, Covet; `basic`, then, once it has
## hit, a user holding nothing takes its target's item, "{pokemon} stole
## {target}'s {item}!", by the two Pokémon's sides as Bind's words. The
## item goes back after the battle (`kept_item`), but the player's Pokémon
## keeps one taken from a wild Pokémon, as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not user.held_item.is_empty() or not _Items.can_lose(battle, target):
			continue
		var item := target.held_item
		battle.events.append(
			WgBattleEvent.message(
				words(user, target),
				{
					"pokemon": user.name(),
					"target": target.name(),
					"item": _Items.item_name(battle, item)
				},
				user
			)
		)
		user.held_item = item
		target.held_item = &""
		# The player's Pokémon stealing from a wild one.
		if battle.setup.kind != &"trainer" and user.side == 0:
			user.kept_item = item
			target.kept_item = &""
	return true


## Its words' key: by the user's side; the player's Pokémon stealing a
## trainer's, `.from_foe`.
static func words(user: WgBattler, target: WgBattler) -> String:
	var base := "wg.battle.stole"
	if user.side == 0:
		return base + (".from_foe" if target.key(base).ends_with(".foe") else "")
	return user.key(base)
