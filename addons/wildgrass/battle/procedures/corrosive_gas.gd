## `corrosive_gas` (spec MOV-435): each of its targets loses the item it can
## lose (`can_lose()` of `battle_items.gd`: not through Sticky Hold nor a
## doll), "{pokemon} corroded {target}'s {item}!" (59:2022), back after the
## battle, as the reference's; "But it failed!" when none can.
## Why: Better than the reference: neither Recycle nor Harvest gets it
## back, as the main games.
extends WgMoveProcedure

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.any(
		func(target: WgBattler) -> bool: return _Items.can_lose(battle, target, user)
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not _Items.can_lose(battle, target, user):
			continue
		battle.say(
			at_target("wg.battle.corroded", target),
			{
				"pokemon": user.name(),
				"target": target.name(),
				"item": _Items.item_name(battle, target.held_item)
			},
			user
		)
		_Items.change_item(battle, target, &"", user, move)
		target.used_up_item = &""
	return true
