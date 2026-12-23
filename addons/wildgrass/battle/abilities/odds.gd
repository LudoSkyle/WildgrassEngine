## Tangled Feet, Serene Grace and Super Luck (design 41, batch 37), as the
## reference's, with no banner:
## - Tangled Feet: the chance of a move reaching its confused holder × 0.5,
##   unless the move's user breaks the mold;
## - Serene Grace: its moves' added effects' chance × 2;
## - Super Luck: its moves' critical stage + 1.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func chance_of_hit_multiplier(user: WgBattler, target: WgBattler, _move: WgMove) -> float:
	if (
		name == &"tangled_feet"
		and target == holder
		and holder.effect(&"confusion") != null
		and not _BattleAbilities.breaks_the_mold(current_battle, user, holder)
	):
		return 0.5
	return 1.0


func effect_chance_modifier(_move: WgMove) -> float:
	return 2.0 if name == &"serene_grace" else 1.0


func critical_count_modifier(user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return 1 if name == &"super_luck" and user == holder else 0
