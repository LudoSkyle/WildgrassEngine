## Natural Cure (design 41, batch 39), as the reference's: its holder
## leaving the field for another has its status cured, unsaid.
extends WgAbilityEffect


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who != holder or who == with:
		return
	battle.cure(holder)
