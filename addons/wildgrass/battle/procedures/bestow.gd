## `bestow` (design 41, batch 13): Bestow, as the reference's: its user
## gives its item to the target, "{pokemon} received {item} from
## {target}!" by the two Pokémon's sides (19:1117 to 19:1123), the giver
## the target of those words; "But it failed!" when its user can't lose its
## item (`can_lose()` of `battle_items.gd`) or the target holds one. The
## item lost counts as its user's last (`used_up_item`: Recycle). After the
## battle each holds its own again, but a wild foe keeps one the player's
## Pokémon gave it.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")


func _init() -> void:
	sure_effect = true


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if (
		targets.is_empty()
		or not _BattleItems.can_lose(battle, user, user)
		or not targets[0].held_item.is_empty()
		or not _BattleItems.can_receive(battle, targets[0], user.held_item)
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var target := targets[0]
	var item := user.held_item
	var words := {
		"pokemon": target.name(),
		"target": user.name(),
		"item": _BattleItems.item_name(battle, item),
	}
	_BattleItems.change_item(battle, target, item, user, move)
	_BattleItems.change_item(battle, user, &"", user, move)
	if battle.setup.kind != &"trainer" and target.side == 1 and user.kept_item == item:
		user.kept_item = &""
	battle.say(at_target("wg.battle.bestowed", user), words, target)
	return true
