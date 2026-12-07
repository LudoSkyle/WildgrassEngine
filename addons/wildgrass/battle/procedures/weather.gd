## `weather` (feature 33, step 5e): Rain Dance, Sunny Day, Sandstorm and
## Hail start their weather, "It started to rain!", in place of another;
## the same weather already: "But it failed!", as the reference's.
extends WgMoveProcedure

const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
## The weather each move starts.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"rain_dance": &"rain",
	&"sunny_day": &"sunny",
	&"sandstorm": &"sandstorm",
	&"hail": &"hail",
}
## The item held that makes each weather last `weather_rock_turns`.
const ROCKS: Dictionary[StringName, StringName] = {
	&"rain": &"damp_rock",
	&"sunny": &"heat_rock",
	&"sandstorm": &"smooth_rock",
	&"hail": &"icy_rock",
}


## On the whole field: no target to reach or miss.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]) -> bool:
	var weather: StringName = WEATHERS.get(move.id, &"")
	if weather.is_empty() or (battle.weather != null and battle.weather.name == weather):
		battle.say("wg.battle.failed")
		return false
	var turns := (
		battle.config.weather_rock_turns
		if user.held_item == ROCKS[weather]
		else battle.config.weather_turns
	)
	if battle.weather != null:
		battle.weather.kill()
	battle.weather = _Weather.new(weather, turns)
	battle.say(_Weather.STARTED[weather])
	return true
