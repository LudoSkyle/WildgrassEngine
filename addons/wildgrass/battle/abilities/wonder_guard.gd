## Wonder Guard (design 41, batch 37), as the reference's: a damaging move
## on its holder that is not super effective is kept off, its banner
## shown; Struggle goes through, and a move of a mold breaker.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if (
		target != holder
		or move.effect == &"struggle"
		or move.category == WgMove.Category.STATUS
		or _BattleAbilities.breaks_the_mold(battle, user, holder)
		or _BattleFormulas.type_factor(battle, move.type, target, user) > 1.0
	):
		return false
	show_banner(battle)
	return true
