## The weather of a battle (feature 33, step 5e): rain, harsh sunlight, a
## sandstorm or hail, for the `battle` config's `weather_turns` (with its
## rock, `weather_rock_turns`), counting the turn it starts. At each end of
## turn, a sandstorm or hail says it rages; on its last, the weather ends
## with its words, as the reference's. Rain makes Water moves ×1.5 and
## Fire moves ×0.5, harsh sunlight the other way round (step 6).
extends WgBattleEffect

## Each weather's damage factor by the move's type.
const FACTORS: Dictionary[StringName, Dictionary] = {
	&"rain": {&"water": 1.5, &"fire": 0.5},
	&"sunny": {&"fire": 1.5, &"water": 0.5},
}

## Its words as it starts.
const STARTED: Dictionary[StringName, String] = {
	&"rain": "wg.battle.rain",
	&"sunny": "wg.battle.sunny",
	&"sandstorm": "wg.battle.sandstorm",
	&"hail": "wg.battle.hail",
}
## At each end of turn but its last.
const RAGING: Dictionary[StringName, String] = {
	&"sandstorm": "wg.battle.sandstorm.raging",
	&"hail": "wg.battle.hail.raging",
}

## Turns left, this one counted.
var turns := 0


func _init(weather: StringName, weather_turns: int) -> void:
	name = weather
	turns = weather_turns


func mod1_multiplier(_user: WgBattler, _target: WgBattler, move: WgMove, _critical: bool) -> float:
	var factors: Dictionary = FACTORS.get(name, {})
	return float(factors.get(move.type, 1.0))


func on_end_turn_event(battle: WgBattle) -> void:
	turns -= 1
	if turns > 0:
		if RAGING.has(name):
			battle.say(RAGING[name])
		return
	if battle.weather == self:
		battle.weather = null
	kill()
	if STARTED.has(name):
		battle.say(STARTED[name] + ".ended")
