## Drizzle, Drought, Sand Stream and Snow Warning (feature 33, step 6b), as
## the reference's: on entering, its banner, then its weather for 5 turns
## (8 with its rock held), with its words. Already on (even under Air
## Lock), or refused by a primal weather: nothing, unsaid. Snow Warning
## brings hail, as the reference's (snow, in the main games since
## Generation IX: the `rules` config's `snow_warning_snow`).
extends WgAbilityEffect

const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

## The weather each ability brings.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"drizzle": &"rain",
	&"drought": &"sunny",
	&"sand_stream": &"sandstorm",
	&"snow_warning": &"hail",
}


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	var weather: StringName = WEATHERS.get(name, &"")
	if name == &"snow_warning" and battle.rules.snow_warning_snow:
		weather = &"snow"
	if with != holder or weather.is_empty():
		return
	if not _Weather.appliable(battle, weather):
		return
	show_banner(battle)
	_Weather.start(battle, weather, holder, "", true)
