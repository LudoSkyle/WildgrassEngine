## Mold Breaker, Teravolt and Turboblaze (feature 33, step 6c), as the
## reference's: on entering, its banner and its words: "{pokemon} breaks
## the mold!" (19:442), Teravolt's "{pokemon} is radiating a bursting
## aura!" (19:502), Turboblaze's "{pokemon} is radiating a blazing aura!"
## (19:505); then each ability that can be ignored asks the launcher
## (`battle_abilities.gd`'s `breaks_the_mold()`), which shows this banner
## once a move, the first time it is asked.
extends WgAbilityEffect

## Each ability's words as its Pokémon comes in.
const KEYS: Dictionary[StringName, String] = {
	&"mold_breaker": "wg.battle.mold_breaker",
	&"teravolt": "wg.battle.teravolt",
	&"turboblaze": "wg.battle.turboblaze",
}

## True once its banner was shown for the move being used.
var shown := false


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	show_banner(battle)
	battle.say(String(KEYS.get(name, KEYS[&"mold_breaker"])), {"pokemon": holder.name()}, holder)


func on_move_prevention_user(
	_battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user == holder:
		shown = false
	return &""
