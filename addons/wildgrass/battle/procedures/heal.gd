## `heal` (feature 33, step 5d): Recover and its kind, Heal Pulse; each
## target gets back half its max HP (at least 1), "{pokemon}'s HP was
## restored."; one at full HP, "{pokemon}'s HP is full!"; one under Heal
## Block (Heal Pulse's target), full or not, "{pokemon} was prevented from
## healing due to Heal Block!". Heal Pulse from a Mega Launcher heals three
## quarters, as the main games (`LAUNCHED`). With no one to
## heal, the move failed in its user's history (the reference counts it a
## success).
extends WgMoveProcedure

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
## The moves that heal three quarters from a Mega Launcher.
const LAUNCHED: Array[StringName] = [&"heal_pulse"]

## The moves a doll keeps off, its flag or not, as the reference's.
const DOLL_STOPS: Array[StringName] = [&"heal_pulse", &"floral_healing"]


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var hurt := false
	for target in targets:
		hurt = hurt or helps(target, move)
	return super(battle, user, move, targets) and hurt


## True if `move` has something to give `target`: HP it lacks.
func helps(target: WgBattler, _move: WgMove) -> bool:
	return target.hp < target.max_hp


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var launched := move.id in LAUNCHED and user.ability == &"mega_launcher"
	for target in targets:
		if not _BattleHealth.blocked(target) and not _BattleHealth.can_heal(battle, target):
			battle.say("wg.battle.hp_full", {"pokemon": target.name()}, target)
		else:
			@warning_ignore("integer_division")
			var amount := target.max_hp * 3 / 4 if launched else amount_of(battle, target, move)
			_BattleHealth.heal(battle, target, amount)
	return true


## Heal Pulse does nothing to a target behind a doll, as the reference's:
## "It doesn't affect…".
func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if target != user and target.effect(&"substitute") != null and move.id in DOLL_STOPS:
		return true
	return super(battle, user, target, move)


## The HP `target` gets back from `move`: half its max HP.
func amount_of(_battle: WgBattle, target: WgBattler, _move: WgMove) -> int:
	@warning_ignore("integer_division")
	return target.max_hp / 2
