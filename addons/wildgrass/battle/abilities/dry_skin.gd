## Dry Skin (feature 33, step 6d): Water moves heal the holder as Water
## Absorb (`type_absorb.gd`), Fire moves hit it × 1.25; at the end of
## turn, 1/8 of its max HP back in the rain, its banner and words (none
## when full nor under Heal Block), 1/8 lost in the sun, its banner only. Unless the move's
## user breaks the mold, as the main games (the reference never tests it
## for Fire, and lets the Water move go on once healed).
extends "res://addons/wildgrass/battle/abilities/type_absorb.gd"


func base_power_multiplier(user: WgBattler, target: WgBattler, move: WgMove, _power: int) -> float:
	if target != holder or move.type != &"fire":
		return 1.0
	return 1.0 if _BattleAbilities.breaks_the_mold(current_battle, user, holder) else 1.25


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive():
		return
	var weather := _BattleAbilities.weather_of(self)
	if weather == &"rain" and _BattleHealth.can_heal(battle, holder):
		show_banner(battle)
		@warning_ignore("integer_division")
		_BattleHealth.heal(battle, holder, holder.max_hp / 8)
	elif weather == &"sunny":
		show_banner(battle)
		@warning_ignore("integer_division")
		battle.hurt(holder, maxi(holder.max_hp / 8, 1))
