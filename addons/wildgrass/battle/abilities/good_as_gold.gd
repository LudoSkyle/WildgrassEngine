## Good as Gold, as the main games: another's status move doesn't reach the
## holder, an ally's neither (Helping Hand): its banner, then "It doesn't
## affect {pokemon}…"; its user then pays nothing for it (Memento, Curse,
## Strength Sap). Not a move on every Pokémon (`all_pokemon`: Haze, Perish
## Song), nor one laid on a side, which no target keeps off (Spikes,
## Reflect); nor a mold breaker's.
## Why: The reference lets a move on several foes through (Growl), and a
## mold breaker's kept off.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.target == &"all_pokemon":
		return false
	if move.category != WgMove.Category.STATUS or _BattleAbilities.breaks_the_mold(battle, user):
		return false
	show_banner(battle)
	return true
