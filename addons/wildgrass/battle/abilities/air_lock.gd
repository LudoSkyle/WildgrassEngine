## Air Lock and Cloud Nine (feature 33, step 6b), as the reference's: on
## entering, its banner and "The effects of the weather disappeared.", even
## with no weather on. While it is on the field, the weather does nothing
## but count its turns (`battle_field.gd`'s `weather_effect()`).
extends WgAbilityEffect


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	show_banner(battle)
	battle.say("wg.battle.weather_gone")
