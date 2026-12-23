## Oblivious (feature 33, step 6d): Attract, Captivate and Taunt don't
## affect the holder, its banner, unless the move's user breaks the mold;
## Intimidate doesn't scare it (`intimidate.gd`). Not Encore nor Torment,
## as the main games (the reference keeps those off too). After each
## action, a love or a taunt it has anyway (a mold breaker's, or its
## ability gained after) is cured (design 39, batch 2): its banner, then
## each one's words as it ends; as the main games, where the reference's
## cures every mental effect (`battle_mental.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleMental := preload("res://addons/wildgrass/battle/battle_mental.gd")

## The moves it keeps off.
const KEPT_OFF: Array[StringName] = [&"attract", &"captivate", &"taunt"]
## The effects it cures after each action.
const CURED: Array[StringName] = [&"attract", &"taunt"]


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.id not in KEPT_OFF:
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	return true


func on_post_action_event(battle: WgBattle) -> void:
	if not _BattleMental.has_any(holder, CURED):
		return
	show_banner(battle)
	_BattleMental.cure(battle, holder, CURED)
