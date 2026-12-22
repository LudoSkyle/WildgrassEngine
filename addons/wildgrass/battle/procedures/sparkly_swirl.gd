## `sparkly_swirl` (spec MOV-424): `basic`, then the status of each
## Pokémon of its user's trainer still standing, on the field or not, and
## of its allies on the field is cured, each said, as the reference's;
## nothing more when a doll took the blow.
## Why: Better than the reference: an ally's status is cured though none of
## its user's own trainer's has one, as the main games; the reference then
## does nothing.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	for battler: WgBattler in battle.sides[user.side]:
		if (
			battler.is_alive()
			and not battler.status.is_empty()
			and (battler.trainer_index == user.trainer_index or battler.on_field())
		):
			battle.cure(battler, true)
	return true
