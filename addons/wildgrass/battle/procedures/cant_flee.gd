## `cantflee` (feature 33, step 5c): Mean Look, Block, Anchor Shot…; its
## target can neither run away nor switch out while its user stays on the
## field, "{pokemon} can no longer escape!". A status move does nothing to
## a Ghost, and fails on a target already held; a damaging one does not hold
## the holder of a Covert Cloak, as the reference's. Fairy Lock
## (`FIELD_LOCKS`), this procedure in the sample's data, locks the field
## instead, as the main games: "No one will be able to run away during the
## next turn!" (`effects/fairy_lock.gd`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _CovertCloak := preload("res://addons/wildgrass/battle/items/covert_cloak.gd")
const _Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const _FairyLock := preload("res://addons/wildgrass/battle/effects/fairy_lock.gd")
## The moves that lock the field for the next turn, holding no one.
const FIELD_LOCKS: Array[StringName] = [&"fairy_lock"]


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if move.id not in FIELD_LOCKS:
		return super(battle, user, move, targets)
	animate(battle, user, move, targets)
	battle.field_effects.append(_FairyLock.new())
	battle.say("wg.battle.fairy_lock")
	return true


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		(
			move.category == WgMove.Category.STATUS
			and battle.rules.ghosts_escape
			and target.has_type(&"ghost")
		)
		or super(battle, user, target, move)
	)


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var held := false
	for target in targets:
		if not target.is_alive() or target.effect(&"cant_escape") != null:
			continue
		if _CovertCloak.keeps_off(battle, user, target, move):
			continue
		target.add_effect(_Held.new(user))
		battle.say("wg.battle.cant_escape_now", {"pokemon": target.name()}, target)
		held = true
	if not held and move.category == WgMove.Category.STATUS:
		battle.say("wg.battle.failed")
	return held
