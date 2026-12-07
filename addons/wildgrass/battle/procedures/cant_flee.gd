## `cantflee` (feature 33, step 5c): Mean Look, Block, Anchor Shot…; its
## target can neither run away nor switch out while its user stays on the
## field, "{pokemon} can no longer escape!". A status move does nothing to
## a Ghost, and fails on a target already held. Fairy Lock has this
## procedure in the sample's data: it holds its target so.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Held := preload("res://addons/wildgrass/battle/effects/held.gd")


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		(move.category == WgMove.Category.STATUS and target.has_type(&"ghost"))
		or super(battle, user, target, move)
	)


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var held := false
	for target in targets:
		if not target.is_alive() or target.effect(&"cant_escape") != null:
			continue
		target.add_effect(_Held.new(user))
		battle.say("wg.battle.cant_escape_now", {"pokemon": target.name()}, target)
		held = true
	if not held and move.category == WgMove.Category.STATUS:
		battle.say("wg.battle.failed")
	return held
