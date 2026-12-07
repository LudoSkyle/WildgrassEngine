## `solar_beam` (feature 33, step 6b): Solar Beam and Solar Blade, a
## two-turn move that hits at once in harsh sunlight, with half its power
## in rain, a sandstorm or hail, as the reference's (which keeps the half's
## fraction; here it is rounded down).
extends "res://addons/wildgrass/battle/procedures/two_turns.gd"

## The weathers that halve its power.
const HALVING: Array[StringName] = [&"rain", &"sandstorm", &"hail"]


func shortcut(battle: WgBattle, _user: WgBattler, _move: WgMove) -> bool:
	return _BattleField.weather_felt(battle) == &"sunny"


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	@warning_ignore("integer_division")
	return power / 2 if _BattleField.weather_felt(battle) in HALVING else power
