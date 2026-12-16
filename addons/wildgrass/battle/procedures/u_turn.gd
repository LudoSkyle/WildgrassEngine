## `u_turn` (feature 33, step 5f): U-turn, Volt Switch; `basic`, then its
## user leaves, once it has hit: the player chooses who comes, a trainer's
## draws one, right after the move. Nothing holds it (Wrap, Mean Look), as
## the reference's; with no one to come, it stays, and holding a Red
## Card, as the reference's. Already made to leave (its target's Red
## Card), it leaves that way only, as the main games.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if user.held_item == &"red_card":
		return true
	if not battle.switch_requests.any(func(asked: Dictionary) -> bool: return asked["who"] == user):
		battle.switch_requests.append({"who": user})
	return true
