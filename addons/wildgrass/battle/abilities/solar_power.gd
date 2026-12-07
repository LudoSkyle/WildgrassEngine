## Solar Power (feature 33, step 6c), as the reference's: in the sun felt,
## the holder's Special Attack ×1.5; at each end of turn, its banner and
## 1/8 of its max HP lost (at least 1), unsaid.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func stat_modifier(stat: StringName) -> float:
	if stat == &"special_attack" and _BattleAbilities.weather_of(self) == &"sunny":
		return 1.5
	return 1.0


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or _BattleAbilities.weather_of(self) != &"sunny":
		return
	show_banner(battle)
	@warning_ignore("integer_division")
	battle.hurt(holder, maxi(holder.max_hp / 8, 1))
