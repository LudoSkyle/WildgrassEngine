## Rain Dish (feature 33, step 6c) and Ice Body (step 6e), as the
## reference's: at the end of turn in the rain (Rain Dish) or hail or snow
## (Ice Body) felt, a holder not at full HP shows its banner and gets back 1/16
## of its max HP (at least 1), "{pokemon}'s HP was restored."; under Heal
## Block, its banner and "{pokemon} was prevented from healing due to Heal
## Block!" each turn. Hail spares Ice Body (`weather.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

## The weather each needs.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"rain_dish": &"rain",
	&"ice_body": &"hail",
}


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or not _BattleHealth.can_heal(battle, holder, false):
		return
	if not _BattleAbilities.feels(self, WEATHERS.get(name, &"-")):
		return
	show_banner(battle)
	@warning_ignore("integer_division")
	_BattleHealth.heal(battle, holder, holder.max_hp / 16)
