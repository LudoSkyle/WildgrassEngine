## Mold Breaker, Teravolt and Turboblaze (feature 33, step 6c), as the
## reference's: on entering, its banner and "{pokemon} breaks the mold!"
## (19:442); then each ability that can be ignored asks the launcher
## (`battle_abilities.gd`'s `breaks_the_mold()`), which shows this banner
## once a move, the first time it is asked.
extends WgAbilityEffect

## True once its banner was shown for the move being used.
var shown := false


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	show_banner(battle)
	battle.say("wg.battle.mold_breaker", {"pokemon": holder.name()}, holder)


func on_move_prevention_user(
	_battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user == holder:
		shown = false
	return &""
