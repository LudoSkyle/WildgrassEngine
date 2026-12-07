## Oblivious (feature 33, step 6d): Attract, Captivate and Taunt don't
## affect the holder, its banner, unless the move's user breaks the mold;
## Intimidate doesn't scare it (`intimidate.gd`). Not Encore nor Torment,
## as the main games (the reference keeps those off too). Its cures after
## an action wait for those moves' effects.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The moves it keeps off.
const KEPT_OFF: Array[StringName] = [&"attract", &"captivate", &"taunt"]


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.id not in KEPT_OFF:
		return false
	if _BattleAbilities.breaks_the_mold(battle, user):
		return false
	show_banner(battle)
	return true
