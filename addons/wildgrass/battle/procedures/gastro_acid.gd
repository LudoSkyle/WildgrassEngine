## `gastro_acid` (design 39, batch 6): Gastro Acid, as the reference's:
## each target's ability suppressed until it leaves the field (the effect
## `ability_suppressed`), "{pokemon}'s Ability was suppressed!" (19:565).
## A target already suppressed, or holding one of `UNCHANGEABLE` of
## `battle_abilities.gd` (Schooling), is not affected: "It doesn't affect
## {pokemon}…". It goes through a doll, as the reference's.
extends WgMoveProcedure

const _AbilitySuppressed := preload("res://addons/wildgrass/battle/effects/ability_suppressed.gd")
const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		target.effect(&"ability_suppressed") != null
		or target.ability in _BattleAbilities.UNCHANGEABLE
		or _BattleAbilities.shielded(battle, target)
		or super(battle, user, target, move)
	)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		suppress(battle, target)
	return true


## `target`'s ability suppressed until it leaves the field, said (Core
## Enforcer's too).
static func suppress(battle: WgBattle, target: WgBattler) -> void:
	target.add_effect(_AbilitySuppressed.new())
	battle.say("wg.battle.ability_suppressed", {"pokemon": target.name()}, target)
