## Swift Swim and Chlorophyll (feature 33, step 6c), as the reference's:
## the holder's Speed ×2 in the rain, in the sun, felt; the turn's order
## reads it, running away doesn't.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The weather each needs.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"swift_swim": &"rain",
	&"chlorophyll": &"sunny",
}


func stat_modifier(stat: StringName) -> float:
	if stat == &"speed" and _BattleAbilities.weather_of(self) == WEATHERS.get(name, &"-"):
		return 2.0
	return 1.0
