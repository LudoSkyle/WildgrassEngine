## `core_enforcer` (design 41, batch 11): Core Enforcer, as the reference's:
## `basic`, then, sure, each target standing that has played this turn
## before it (a move, or a bag item used in its place), its ability not
## suppressed already, has it suppressed as Gastro Acid's, "{pokemon}'s
## Ability was suppressed!", whatever the ability (Multitype too).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _GastroAcid := preload("res://addons/wildgrass/battle/procedures/gastro_acid.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if (
			target.is_alive()
			and (target.acted or target.used_item)
			and target.effect(&"ability_suppressed") == null
			and not _BattleAbilities.shielded(battle, target)
		):
			_GastroAcid.suppress(battle, target)
	return true
