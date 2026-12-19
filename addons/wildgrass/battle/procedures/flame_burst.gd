## `flame_burst` (design 41, batch 9): `basic`; then each ally next to each
## target loses 1/16 of its max HP (at least 1), silently, as the
## reference's: not with Magic Guard; past a doll.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The share of its max HP each ally loses.
const SPLASH := 16


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	super(battle, user, move, targets)
	for target in targets:
		for ally in _BattleTargets.near(target, battle.allies_of(target)):
			if _BattleAbilities.hurt_indirectly(ally):
				@warning_ignore("integer_division")
				battle.hurt(ally, maxi(ally.max_hp / SPLASH, 1))
	return true
