## `u_turn` (feature 33, step 5f): U-turn, Volt Switch; `basic`, then its
## user leaves, once it has hit: the player chooses who comes, a trainer's
## draws one, right after the move. Nothing holds it (Wrap, Mean Look), as
## the reference's; with no one to come, it stays, and holding a Red
## Card, as the reference's. Already made to leave (its target's Red
## Card), it leaves that way only, as the main games. It stays when a
## target leaves by its Eject Button, as the main games, or still holds
## one (knocked out, no one to come), as the reference's; and when a
## target is to leave by its Emergency Exit or Wimp Out, as the main games.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	if user.active_item(battle) == &"red_card":
		return true
	if targets.any(
		func(target: WgBattler) -> bool: return target.active_item(battle) == &"eject_button"
	):
		return true
	for effect in battle.each_effects(targets):
		if effect.holder in targets and effect.leaves_after_action(battle):
			return true
	if not battle.switch_requests.any(
		func(asked: Dictionary) -> bool: return asked["who"] == user or asked["who"] in targets
	):
		battle.switch_requests.append({"who": user})
	return true
