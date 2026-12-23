## `trick` (feature 33, step 5f): Trick, Switcheroo. The user and its
## target swap their items, "{pokemon} switched items with its target!",
## then "{pokemon} obtained {item}." when the user got one, as the
## reference's. It fails, said, when neither holds one, or one's item
## can't change hands (the reference: when neither can). Both go back
## after the battle (`kept_item`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.any(_can_swap.bind(battle, user)):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not _can_swap(target, battle, user):
			continue
		var item := target.held_item
		_Items.change_item(battle, target, user.held_item, user, move)
		_Items.change_item(battle, user, item, user, move)
		battle.say("wg.battle.switched_items", {"pokemon": user.name()}, user)
		if not item.is_empty():
			battle.say(
				"wg.battle.obtained",
				{"pokemon": user.name(), "item": _Items.item_name(battle, item)},
				user
			)
	return true


## True if `user` and `target` can swap: at least one holding an item, each
## one held able to change hands.
static func _can_swap(target: WgBattler, battle: WgBattle, user: WgBattler) -> bool:
	if not user.is_alive() or not target.is_alive():
		return false
	if user.held_item.is_empty() and target.held_item.is_empty():
		return false
	for holder: WgBattler in [user, target]:
		if not holder.held_item.is_empty() and not _Items.can_lose(battle, holder, user):
			return false
	return (
		_Items.can_receive(battle, target, user.held_item)
		and _Items.can_receive(battle, user, target.held_item)
	)
