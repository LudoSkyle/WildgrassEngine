## `court_change` (design 39, batch 5): Court Change, as the reference's:
## the effects on the two sides swapped (the hazards, the walls, Mist, a
## Pledge's field), then its words ("… swapped the battle effects affecting
## each side of the field!"), said even with none.
## Why: Better than the reference: each effect swapped takes its new side,
## its words and whom it guards with it, as the main games; the
## reference's keeps its old one, a Reflect taken across guarding no one.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var sides := battle.side_effects
	var player: Array = sides[0]
	sides[0] = sides[1]
	sides[1] = player
	for index in sides.size():
		for effect: WgBattleEffect in sides[index]:
			effect.on_side_swap(index)
	battle.say("wg.battle.court_change", {"pokemon": user.name()}, user)
	return true
