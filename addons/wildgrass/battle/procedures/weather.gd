## `weather` (feature 33, steps 5e and 6b): Rain Dance, Sunny Day,
## Sandstorm and Hail start their weather, "It started to rain!", in place
## of another (`effects/weather.gd`'s `start()`); the same weather already:
## "But it failed!"; refused by a primal weather, its words, as the
## reference's.
extends WgMoveProcedure

const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
## The weather each move starts.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"rain_dance": &"rain",
	&"sunny_day": &"sunny",
	&"sandstorm": &"sandstorm",
	&"hail": &"hail",
}


## On the whole field: no target to reach or miss.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]) -> bool:
	var weather: StringName = WEATHERS.get(move.id, &"")
	if weather.is_empty() or not _Weather.start(battle, weather, user):
		battle.say("wg.battle.failed")
		return false
	return true
