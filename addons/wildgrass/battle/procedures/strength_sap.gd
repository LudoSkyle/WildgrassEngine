## `strength_sap` (design 41, batch 29): Strength Sap, as the reference's:
## its stage (Attack down one), then its user gets back its target's
## Attack as it is then (× 1.3 with a Big Root it can use), "{pokemon}'s
## HP was restored."; at full HP, "{pokemon}'s HP is full!". A target's
## Liquid Ooze hurts it instead (`abilities/liquid_ooze.gd`). "But it
## failed!" when each target's Attack can't fall: at -6, or at +6 with
## Contrary.
## Why: Better than the reference: a target's Contrary is its ability; the
## reference looks for it among its effects, where it never is.
extends WgMoveProcedure

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
## A Big Root's increase, in hundredths.
const BIG_ROOT_PERCENT := 130


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(_bottomed):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var amount := _BattleFormulas.stat_of(battle, target, &"attack")
		if user.active_item(battle) == &"big_root":
			@warning_ignore("integer_division")
			amount = amount * BIG_ROOT_PERCENT / 100
		if not _oozed(battle, user, target, amount):
			_BattleHealth.heal_or_say_full(battle, user, amount)
	return true


## True if `target`'s Attack can't fall.
static func _bottomed(target: WgBattler) -> bool:
	var most := WgBattler.MOST_STAGE if target.ability == &"contrary" else -WgBattler.MOST_STAGE
	return target.stages.get(&"attack", 0) == most


## True if an effect keeps `user` from draining `amount` from `target`
## (Liquid Ooze), its words given.
static func _oozed(battle: WgBattle, user: WgBattler, target: WgBattler, amount: int) -> bool:
	for effect in _BattleField.each_effects(battle, [user, target], false):
		if effect.on_drain_prevention(battle, user, target, amount) == WgBattleEffect.PREVENT:
			return true
	return false
