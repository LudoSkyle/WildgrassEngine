## The weather of a battle (feature 33, steps 5e and 6b): rain, harsh
## sunlight, a sandstorm or hail, for the `battle` config's `weather_turns`
## (with its rock, `weather_rock_turns`), counting the turn it starts; the
## map's lasts the whole battle (`turns` below 0). At each end of turn, a
## sandstorm or hail says it rages, then hurts each battler it can (1/16 of
## its max HP, at least 1), with its words; on its last, the weather ends
## with its words, as the reference's. Rain makes Water moves ×1.5 and Fire
## moves ×0.5, harsh sunlight the other way round; a sandstorm makes a Rock
## type's Special Defense ×1.5. Unless `felt` is false (Air Lock, Cloud
## Nine: `battle_field.gd`), when it only counts its turns. Fog, the map's
## only, changes nothing but what reads any weather (Moonlight's heal,
## Weather Ball's power), as the reference's; Defog lifts it.
extends WgBattleEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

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
	&"fog": "wg.battle.fog",
}
## At each end of turn but its last.
const RAGING: Dictionary[StringName, String] = {
	&"sandstorm": "wg.battle.sandstorm.raging",
	&"hail": "wg.battle.hail.raging",
}
## The item held that makes each weather last `weather_rock_turns`.
const ROCKS: Dictionary[StringName, StringName] = {
	&"rain": &"damp_rock",
	&"sunny": &"heat_rock",
	&"sandstorm": &"smooth_rock",
	&"hail": &"icy_rock",
}
## Who a sandstorm or hail doesn't hurt: its types, its abilities; and
## anyone holding `SPARED_ITEM` or out of reach (Dig, Dive).
const SPARED: Dictionary[StringName, Dictionary] = {
	&"sandstorm":
	{
		"types": [&"rock", &"ground", &"steel"],
		"abilities": [&"magic_guard", &"sand_veil", &"sand_rush", &"sand_force", &"overcoat"],
	},
	&"hail":
	{
		"types": [&"ice"],
		"abilities": [&"magic_guard", &"ice_body", &"snow_cloak", &"overcoat"],
	},
}
const SPARED_ITEM := &"safety_goggles"

## Turns left, this one counted; below 0, it never ends (the map's).
var turns := 0
## False while Air Lock or Cloud Nine is on the field: it does nothing but
## count its turns. Set each time the effects are asked.
var felt := true


func _init(weather: StringName, weather_turns: int) -> void:
	name = weather
	turns = weather_turns


## `name` starts in place of the weather on, for 5 turns (8 when `user`
## holds its rock), with its words: Rain Dance, Drizzle… False, with
## nothing done, if it is already on.
static func start(battle: WgBattle, weather: StringName, user: WgBattler) -> bool:
	if battle.weather != null and battle.weather.name == weather:
		return false
	var turns_on := (
		battle.config.weather_rock_turns
		if user != null and user.active_item(battle) == ROCKS.get(weather, &"")
		else battle.config.weather_turns
	)
	if battle.weather != null:
		battle.weather.kill()
	battle.weather = new(weather, turns_on)
	battle.say(STARTED[weather])
	return true


func mod1_multiplier(_user: WgBattler, _target: WgBattler, move: WgMove, _critical: bool) -> float:
	if not felt:
		return 1.0
	var factors: Dictionary = FACTORS.get(name, {})
	return float(factors.get(move.type, 1.0))


func defense_multiplier(
	_user: WgBattler, target: WgBattler, _move: WgMove, stat: StringName
) -> float:
	if felt and name == &"sandstorm" and stat == &"special_defense" and target.has_type(&"rock"):
		return 1.5
	return 1.0


func on_end_turn_event(battle: WgBattle) -> void:
	if turns > 0:
		turns -= 1
		if turns == 0:
			if battle.weather == self:
				battle.weather = null
			kill()
			if STARTED.has(name):
				battle.say(STARTED[name] + ".ended")
			return
	if felt and RAGING.has(name):
		battle.say(RAGING[name])
		_hurt_all(battle)


## True if a sandstorm or hail spares `battler`.
func spares(battle: WgBattle, battler: WgBattler) -> bool:
	var spared: Dictionary = SPARED.get(name, {})
	var types: Array = spared.get("types", [])
	var abilities: Array = spared.get("abilities", [])
	return (
		spared.is_empty()
		or types.any(battler.has_type)
		or battler.ability in abilities
		or battler.active_item(battle) == SPARED_ITEM
		or battler.effect(&"out_of_reach") != null
	)


## Each battler on the field it doesn't spare, the fastest first.
func _hurt_all(battle: WgBattle) -> void:
	for battler in _BattleField.by_speed(battle, battle.fighting()):
		if battle.is_over():
			return
		if spares(battle, battler):
			continue
		battle.say("wg.battle.%s.buffeted" % name, {"pokemon": battler.name()}, battler)
		@warning_ignore("integer_division")
		battle.hurt(battler, maxi(battler.max_hp / 16, 1))
