## Telepathy (feature 33, step 8): an ally's damaging move does not reach
## the holder, its banner and "{pokemon} avoids attacks by its ally
## Pokémon!", unless the ally breaks the mold; its status moves still do.
## The move misses it whole, as the main games (the reference keeps only
## its damage off).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or user.side != holder.side or move.category == WgMove.Category.STATUS:
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	battle.say("wg.battle.telepathy", {"pokemon": holder.name()}, holder)
	return true
