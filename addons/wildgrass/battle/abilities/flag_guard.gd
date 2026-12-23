## Bulletproof and Soundproof (feature 33, step 6e), as the reference's:
## another's ball or bomb move (Bulletproof) or sound move (Soundproof),
## status moves too, doesn't affect the holder; Overcoat a powder move, as
## the main games: its banner, then "It
## doesn't affect {pokemon}..." (19:210), unless the move's user breaks
## the mold. Before the accuracy's draw, as the other immunities (the
## reference draws it first).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The flag of the moves each keeps off.
const FLAGS: Dictionary[StringName, StringName] = {
	&"bulletproof": &"ballistic",
	&"soundproof": &"sound",
	&"overcoat": &"powder",
}


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or not move.has_flag(FLAGS.get(name, &"-")):
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	return true
