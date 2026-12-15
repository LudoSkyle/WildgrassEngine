## Mud Sport and Water Sport (feature 33, step 5d): on the field for the
## `battle` config's `sport_turns`, the power of every Electric move (Mud
## Sport) or Fire move (Water Sport) times the config's `sport_factor`,
## whoever uses it. Its words as it ends.
extends WgBattleEffect

## Its words as it ends.
const ENDED: Dictionary[StringName, String] = {
	&"mud_sport": "wg.battle.mud_sport.ended",
	&"water_sport": "wg.battle.water_sport.ended",
}

## The type of the moves it weakens.
var type: StringName = &""

var _factor := 1.0 / 3.0


func _init(battle: WgBattle, sport: StringName, weakened: StringName) -> void:
	name = sport
	type = weakened
	counter = battle.config.sport_turns
	_factor = battle.config.sport_factor


func base_power_multiplier(
	_user: WgBattler, _target: WgBattler, move: WgMove, _power: int
) -> float:
	return _factor if move.type == type else 1.0


func on_delete(battle: WgBattle) -> void:
	if ENDED.has(name):
		battle.say(ENDED[name])
