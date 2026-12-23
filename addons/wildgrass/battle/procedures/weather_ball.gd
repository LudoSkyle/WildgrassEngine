## `weather_ball` (feature 33, step 6b): `basic`, of the weather's type
## (Fire in harsh sunlight, Water in rain, Ice in hail or snow, Rock in a
## sandstorm) and power 100 in any weather, as the reference's. The move
## played is a copy of it with that type (`played_move()`): its
## immunities, its damage, its effectiveness and the weather's factors
## read it.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## Its type in each weather.
const TYPES: Dictionary[StringName, StringName] = {
	&"sunny": &"fire",
	&"rain": &"water",
	&"hail": &"ice",
	&"snow": &"ice",
	&"sandstorm": &"rock",
}
## Its power in any weather.
const WEATHER_POWER := 100


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	var weather := _BattleField.weather_felt(battle, user)
	if weather.is_empty():
		return super(battle, user, move)
	var played := move.duplicate() as WgMove
	played.type = TYPES.get(weather, move.type)
	played.power = WEATHER_POWER
	return played
