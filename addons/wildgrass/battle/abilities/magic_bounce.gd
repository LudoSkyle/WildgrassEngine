## Magic Bounce (design 41, batch 38), as the reference's: a `reflectable`
## status move reaching its holder is sent back, played by its holder on
## its user as Magic Coat's (`on_move_reflection`), its banner shown; a
## Mold Breaker user goes past it.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_move_reflection(
	battle: WgBattle, user: WgBattler, target: WgBattler, _move: WgMove
) -> bool:
	if target != holder or _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	return true
