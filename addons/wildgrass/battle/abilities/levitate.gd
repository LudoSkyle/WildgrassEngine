## Levitate (feature 33, step 6d), as the reference's: Ground moves but
## status moves don't affect the holder, with no banner, unless the move's
## user breaks the mold. It isn't on the ground (`battle_field.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.type != &"ground" or move.category == WgMove.Category.STATUS:
		return false
	return not _BattleAbilities.breaks_the_mold(battle, user)
