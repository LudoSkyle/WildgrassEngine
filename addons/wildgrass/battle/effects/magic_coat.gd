## Magic Coat's (design 41, batch 20), as the reference's: for the turn,
## a `reflectable` status move reaching its holder is sent back, played by
## its holder on its user, unsaid (`on_move_reflection`); a Mold Breaker
## user goes past it.
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func _init() -> void:
	name = &"magic_coat"
	counter = 1


func on_move_reflection(
	battle: WgBattle, user: WgBattler, target: WgBattler, _move: WgMove
) -> bool:
	return target == holder and not _BattleAbilities.breaks_the_mold(battle, user)
