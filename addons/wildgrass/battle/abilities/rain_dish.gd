## Rain Dish (feature 33, step 6c), as the reference's: at the end of turn
## in the rain felt, a holder not at full HP shows its banner and gets back
## 1/16 of its max HP (at least 1), "{pokemon}'s HP was restored.".
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or holder.hp >= holder.max_hp:
		return
	if _BattleAbilities.weather_of(self) != &"rain":
		return
	show_banner(battle)
	@warning_ignore("integer_division")
	_BattleHealth.heal(battle, holder, holder.max_hp / 16)
