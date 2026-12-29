## `weather` (feature 33, steps 5e and 6b): Rain Dance, Sunny Day,
## Sandstorm, Hail and Snowscape start their weather, "It started to rain!", in place
## of another (`effects/weather.gd`'s `start()`); the same weather already:
## "But it failed!"; refused by a primal weather, its words, as the
## reference's. A move of a game whose id is a weather it registered starts
## that one.
extends WgMoveProcedure

const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
## The weather each move starts.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"rain_dance": &"rain",
	&"sunny_day": &"sunny",
	&"sandstorm": &"sandstorm",
	&"hail": &"hail",
	&"snowscape": &"snow",
}


## On the whole field: no target to reach or miss.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var weather: StringName = _Weather.of_move(battle, move, WEATHERS)
	# Its animation, unless the weather is on already (a refusal's words
	# come after it).
	if not weather.is_empty() and (battle.weather == null or battle.weather.name != weather):
		animate(battle, user, move, targets)
	if weather.is_empty() or not _Weather.start(battle, weather, user):
		battle.say("wg.battle.failed")
		return false
	return true
