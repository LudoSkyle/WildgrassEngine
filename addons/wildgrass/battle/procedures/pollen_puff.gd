## `pollen_puff` (design 41, batch 12): Pollen Puff, `basic` on a foe; on an
## ally, no blow but, sure, half its max HP back (rounded down), "{pokemon}'s
## HP was restored."; at full HP, "{pokemon}'s HP is full!" (19:896). Under
## Heal Block, its user's or the ally's, nothing, unsaid, as the reference's.
##
## Why: Better than the reference: an ally is only healed, as the main games
## (the reference still deals it a blow of no damage).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func _init() -> void:
	sure_effect = true


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var foes: Array[WgBattler] = []
	for target in targets:
		if target.side != user.side:
			foes.append(target)
	var landed := super(battle, user, move, foes)
	return landed or foes.size() < targets.size()


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.side != user.side or _BattleHealth.blocked(user) or _BattleHealth.blocked(target):
			continue
		if not _BattleHealth.can_heal(battle, target):
			battle.say("wg.battle.hp_full", {"pokemon": target.name()}, target)
		else:
			@warning_ignore("integer_division")
			_BattleHealth.heal(battle, target, target.max_hp / 2)
	return true
