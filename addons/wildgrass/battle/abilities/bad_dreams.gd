## Bad Dreams (design 41, batch 39), as the reference's: at the end of a
## turn, its holder standing, each foe asleep or with Comatose loses an
## eighth of its HP (at least 1), unsaid, after the holder's banner shown
## once. Not a foe with Magic Guard.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	var sleeping := battle.foes_of(holder).filter(
		func(foe: WgBattler) -> bool:
			return WgBattle.acts_asleep(foe) and _BattleAbilities.hurt_indirectly(foe)
	)
	if sleeping.is_empty():
		return
	show_banner(battle)
	for foe: WgBattler in sleeping:
		@warning_ignore("integer_division")
		battle.hurt(foe, maxi(foe.max_hp / 8, 1))
