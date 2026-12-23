## `heal_weather` (feature 33, step 5e): Moonlight, Morning Sun and
## Synthesis; `heal`, by the weather: the `battle` config's
## `heal_weather_part` with none, `heal_weather_sun_part` in harsh
## sunlight, `heal_weather_other_part` in another weather (the reference:
## 1/2, 2/3, 1/4). The weather felt: none under Air Lock (step 6b);
## strong winds heal as none, as the reference's.
extends "res://addons/wildgrass/battle/procedures/heal.gd"


func amount_of(battle: WgBattle, target: WgBattler, _move: WgMove) -> int:
	var weather := _BattleField.weather_felt(battle, target)
	var part := battle.config.heal_weather_part
	if not weather.is_empty() and weather != &"strong_winds":
		part = (
			battle.config.heal_weather_sun_part
			if weather == &"sunny"
			else battle.config.heal_weather_other_part
		)
	@warning_ignore("integer_division")
	return target.max_hp * part.x / part.y
