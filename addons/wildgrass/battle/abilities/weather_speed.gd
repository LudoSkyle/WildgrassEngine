## Swift Swim and Chlorophyll (feature 33, step 6c), Sand Rush (step 6e),
## Slush Rush (design 41, batch 34), as the reference's: the holder's
## Speed ×2 in the rain, in the sun, in a sandstorm, in hail or snow,
## felt; the
## turn's order reads it, running away doesn't. The sandstorm spares Sand
## Rush (`weather.gd`); hail hurts a Slush Rush holder as the reference's.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The weather each needs.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"swift_swim": &"rain",
	&"chlorophyll": &"sunny",
	&"sand_rush": &"sandstorm",
	&"slush_rush": &"hail",
}


func stat_modifier(stat: StringName) -> float:
	if stat == &"speed" and _BattleAbilities.feels(self, WEATHERS.get(name, &"-")):
		return 2.0
	return 1.0
