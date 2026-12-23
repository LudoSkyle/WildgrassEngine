## `jaw_lock` (spec MOV-438): `basic`, then its user and its target can
## neither run away nor switch out while both stand on the field (Mean
## Look's effect, `effects/held.gd`, each held by the other), "{pokemon}
## can no longer escape!" for each; neither when one of them is held so
## already, or its target's doll took the blow.
##
## Why: Better than the reference: its user is held by itself, so it stays
## held once its target is gone, a target knocked out included; the main
## games free both (Bulbapedia, Poképédia).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Held := preload("res://addons/wildgrass/battle/effects/held.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if (
			user.is_alive()
			and target.is_alive()
			and user.effect(&"cant_escape") == null
			and target.effect(&"cant_escape") == null
		):
			_hold(battle, user, target)
			_hold(battle, target, user)
	return true


static func _hold(battle: WgBattle, held: WgBattler, by: WgBattler) -> void:
	held.add_effect(_Held.new(by))
	battle.say("wg.battle.cant_escape_now", {"pokemon": held.name()}, held)
