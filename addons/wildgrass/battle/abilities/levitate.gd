## Levitate (feature 33, step 6d), as the reference's: Ground moves but
## status moves don't affect the holder, with no banner, unless the move's
## user breaks the mold or the holder is held on the ground (Gravity, an
## Iron Ball, Smack Down: `battle_field.gd`). Thousand Arrows reaches it,
## as the main games (`REACHING`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
## The Ground moves it doesn't keep off.
const REACHING: Array[StringName] = [&"thousand_arrows"]


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.type != &"ground" or move.category == WgMove.Category.STATUS:
		return false
	if move.id in REACHING:
		return false
	if battle.is_grounded(holder):
		return false
	return not _BattleAbilities.breaks_the_mold(battle, user, holder)
