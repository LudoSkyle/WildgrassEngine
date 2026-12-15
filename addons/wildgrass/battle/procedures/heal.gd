## `heal` (feature 33, step 5d): Recover and its kind, Heal Pulse; each
## target gets back half its max HP (at least 1), "{pokemon}'s HP was
## restored."; one at full HP, "{pokemon}'s HP is full!"; one under Heal
## Block (Heal Pulse's target), full or not, "{pokemon} was prevented from
## healing due to Heal Block!". With no one to
## heal, the move failed in its user's history (the reference counts it a
## success).
extends WgMoveProcedure

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var hurt := false
	for target in targets:
		hurt = hurt or target.hp < target.max_hp
	return super(battle, user, move, targets) and hurt


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not _BattleHealth.blocked(target) and not _BattleHealth.can_heal(battle, target):
			battle.say("wg.battle.hp_full", {"pokemon": target.name()}, target)
		else:
			_BattleHealth.heal(battle, target, amount_of(battle, target))
	return true


## The HP `target` gets back: half its max HP.
func amount_of(_battle: WgBattle, target: WgBattler) -> int:
	@warning_ignore("integer_division")
	return target.max_hp / 2
