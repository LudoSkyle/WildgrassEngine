## Unnerve (design 39), as the reference's: as its holder comes in, its
## banner and "The opposing team is too nervous to eat Berries!" (the
## foe's: "Your team is…", 18:183 and 18:182). What it keeps uneaten is
## the berries' (`healing_berry.gd` reads it by its id).
extends WgAbilityEffect


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	show_banner(battle)
	battle.say("wg.battle.unnerve" + ("" if holder.side == 0 else ".foe"))
