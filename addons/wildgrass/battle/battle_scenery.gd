## Where a battle is fought and under what sky, read from the map as it
## starts (feature 33, step 9; design 41, batch 12): the background shown,
## the weather, the place. Each takes the battles service.
extends RefCounted

## The battle's weather by a map weather's category (`WgWeather.category`).
const BATTLE_WEATHERS: Dictionary[StringName, StringName] = {
	&"rain": &"rain",
	&"sun": &"sunny",
	&"sandstorm": &"sandstorm",
	&"hail": &"hail",
	&"snow": &"snow",
	&"fog": &"fog",
}


## Fills what `setup` leaves empty from the current map (the weather shown
## on it, the place under the player), sets whether it is `outside`, and
## returns the background shown: the one an event chose
## (`WgBattlesService.background`), else the map's; null for none.
static func fill(battles: WgBattlesService, setup: WgBattleSetup) -> Texture2D:
	if setup.weather.is_empty():
		setup.weather = map_weather(battles)
	if setup.place.is_empty():
		setup.place = map_place(battles)
	var current: Variant = battles.maps.current if battles.maps != null else null
	if current is WgMap:
		setup.outside = current.outside
	var shown := battles.background
	if shown == null and current is WgMap:
		shown = current.battle_background
	return shown


## The battle's name of the weather shown on the current map: `rain`,
## `sunny`, `sandstorm`, `hail`, `snow`, `fog`, or the
## category itself, a weather the game registered; empty for none. A map
## inside shows none, unless the `weather` config's `outside_only` is off.
static func map_weather(battles: WgBattlesService) -> StringName:
	var map: WgMap = battles.maps.current if battles.maps != null else null
	if battles.weather == null or map == null:
		return &""
	if not map.outside and battles.weather.config().outside_only:
		return &""
	var category := battles.weather.weather().category
	var own := battles.effect_script(&"weather", category) != null
	return BATTLE_WEATHERS.get(category, category if own else &"")


## The battle's place under the player (design 41, batch 12): its tile's
## `battle_place`; empty with no player or no encounters service.
static func map_place(battles: WgBattlesService) -> StringName:
	var walker := battles.maps.traveller as WgWalker if battles.maps != null else null
	if walker == null or battles.encounters == null:
		return &""
	return battles.encounters.place_at(walker.cell)
