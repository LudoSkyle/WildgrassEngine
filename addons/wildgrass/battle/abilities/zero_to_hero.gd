## Zero to Hero, as the reference's: its holder, leaving the field standing in
## form 0, takes its form 1 for the rest of the battle, unsaid; the next time
## it comes in, its banner, "{pokemon} underwent a heroic transformation!".
extends WgAbilityEffect

## True from its change till it is told.
var _untold := false


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == with:
		return
	if who == holder:
		if (
			holder.is_alive()
			and holder.form == 0
			and holder.pokemon.species_data().find_form(1) != null
		):
			holder.change_form(1)
			_untold = true
	elif with == holder and _untold:
		_untold = false
		show_banner(battle)
		battle.say("wg.battle.zero_to_hero", {"pokemon": holder.name()}, holder)
