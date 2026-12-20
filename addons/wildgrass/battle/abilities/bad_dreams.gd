## Bad Dreams (design 41, batch 39), as the reference's: at the end of a
## turn, its holder standing, each foe asleep or with Comatose loses an
## eighth of its HP (at least 1), unsaid, after the holder's banner shown
## once. Magic Guard doesn't keep it off: the reference doesn't test it.
extends WgAbilityEffect


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	var sleeping := battle.foes_of(holder).filter(WgBattle.acts_asleep)
	if sleeping.is_empty():
		return
	show_banner(battle)
	for foe: WgBattler in sleeping:
		@warning_ignore("integer_division")
		battle.hurt(foe, maxi(foe.max_hp / 8, 1))
