## The weather of a battle (feature 33, steps 5e and 6b): rain, harsh
## sunlight, a sandstorm, hail or snow, for the `battle` config's `weather_turns`
## (with its rock, `weather_rock_turns`), counting the turn it starts; the
## map's lasts the whole battle (`turns` below 0). At each end of turn, a
## sandstorm or hail says it rages, then hurts each battler it can (1/16 of
## its max HP, at least 1), with its words; on its last, the weather ends
## with its words, as the reference's. Rain makes Water moves ×1.5 and Fire
## moves ×0.5, harsh sunlight the other way round; a sandstorm makes a Rock
## type's Special Defense ×1.5, snow an Ice type's Defense; snow hurts no
## one, and each turn's end plays its animation unsaid. Unless `felt` is false (Air Lock, Cloud
## Nine: `battle_field.gd`), when it only counts its turns. Fog, the map's
## only, changes nothing but what reads any weather (Moonlight's heal,
## Weather Ball's power), as the reference's; Defog lifts it.
##
## The primal weathers (design 41, batch 30), each brought by its ability
## (`abilities/primal_weather.gd`), never end by turns: extremely harsh
## sunlight (`hardsun`: Fire ×1.5, Water moves evaporate), heavy rain
## (`hardrain`: Water ×1.5, Fire moves fizzle out) and strong winds
## (`strong_winds`: nothing super effective on a Flying type's Flying).
## While one is on, no other weather starts but another primal one; strong
## winds end at an end of turn with no Delta Stream on the field. Their
## readers count extremely harsh sunlight as sun, heavy rain as rain
## (`COUNTS_AS`), as the reference's.
##
## A game's own (`register_effect(&"weather", …)`) is the same, counting its
## turns and saying `wg.battle.<weather>` as it starts, `.ended` as it ends,
## and carries the game's effect (`own`), asked with it while it is felt.
## Registered under one of the engine's, all that one does falls.
extends WgBattleEffect

const _OutOfReach := preload("res://addons/wildgrass/battle/effects/out_of_reach.gd")
const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

## Each weather's damage factor by the move's type.
const FACTORS: Dictionary[StringName, Dictionary] = {
	&"rain": {&"water": 1.5, &"fire": 0.5},
	&"sunny": {&"fire": 1.5, &"water": 0.5},
	&"hardsun": {&"fire": 1.5},
	&"hardrain": {&"water": 1.5},
}
## The moves a weather gives a factor of their own, whatever their type
## (Hydro Steam), unless their user is sheltered from it (`sheltered()`).
const OWN_FACTORS: Dictionary[StringName, Dictionary] = {
	&"sunny": {&"hydro_steam": 1.5},
}
## What each primal weather counts as for its readers (Solar Beam,
## Chlorophyll…).
const COUNTS_AS: Dictionary[StringName, StringName] = {
	&"hardsun": &"sunny",
	&"hardrain": &"rain",
}
## The weathers that never end by turns, and refuse any other but each
## other, with the words of a weather refused (a move's, not an ability's).
const PRIMAL: Dictionary[StringName, String] = {
	&"hardsun": "wg.battle.hardsun.refused",
	&"hardrain": "wg.battle.hardrain.refused",
	&"strong_winds": "wg.battle.strong_winds.refused",
}
## The moves of a type a primal weather keeps off each target, its words.
const FOILED: Dictionary[StringName, Array] = {
	&"hardsun": [&"water", "wg.battle.hardsun.evaporated"],
	&"hardrain": [&"fire", "wg.battle.hardrain.fizzled"],
}
## The defense a weather raises, `[its stat, the type it raises it for]`.
const SHIELDS: Dictionary[StringName, Array] = {
	&"sandstorm": [&"special_defense", &"rock"],
	&"snow": [&"defense", &"ice"],
}
## A shield's factor.
const SHIELD := 1.5
## The weathers whose turns' end plays their row of `effects`, on the first
## Pokémon fighting, in place of their weather's, as the reference's.
const TURN_EFFECTS: Array[StringName] = [&"strong_winds", &"snow"]
## The ability that keeps strong winds on.
const WINDS_ABILITY := &"delta_stream"

## Its words as it starts.
const STARTED: Dictionary[StringName, String] = {
	&"rain": "wg.battle.rain",
	&"sunny": "wg.battle.sunny",
	&"sandstorm": "wg.battle.sandstorm",
	&"hail": "wg.battle.hail",
	&"snow": "wg.battle.snow",
	&"fog": "wg.battle.fog",
	&"hardsun": "wg.battle.hardsun",
	&"hardrain": "wg.battle.hardrain",
	&"strong_winds": "wg.battle.strong_winds",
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
	&"snow": &"icy_rock",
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
## count its turns; false too with a game's own effect. Set each time the
## effects are asked.
var felt := true
## The game's effect of this weather; null for the engine's.
var own: WgBattleEffect


func _init(weather: StringName, weather_turns: int) -> void:
	name = weather
	turns = weather_turns


## `weather` for `weather_turns` in `battle`, with the game's effect if it
## registered one.
static func make(battle: WgBattle, weather: StringName, weather_turns: int) -> WgBattleEffect:
	var made := new(weather, weather_turns)
	made.current_battle = battle
	made.own = _BattleField.make_effect(battle, &"weather", weather, null)
	return made


## The weather `move` starts: the engine's moves' (`moves`), else the
## game's own of the move's id; empty if none.
static func of_move(battle: WgBattle, move: WgMove, moves: Dictionary) -> StringName:
	return moves.get(move.id, move.id if _is_own(battle, move.id) else &"")


## `weather` starts in place of the weather on, with its words: for 5 turns
## (8 when `user` holds its rock), a primal one for good (Rain Dance,
## Drizzle, Desolate Land…), then the effects on the field are told
## (`tell()`). `words`, a line about `user`, replaces its words (Orichalcum
## Pulse). Brought `by_ability`, it never ends when the `rules` config's
## `ability_weather_ends` is off. False, with nothing done, if it is already on. Refused by a
## primal weather (`refusal()`), nothing starts and its words are said:
## true, as the reference's move, which does not fail. A weather neither the
## engine nor the game knows is logged: false.
static func start(
	battle: WgBattle, weather: StringName, user: WgBattler, words := "", by_ability := false
) -> bool:
	if not STARTED.has(weather) and not _is_own(battle, weather):
		battle.log.warn(&"battle", "unknown weather '%s', not started" % weather)
		return false
	if battle.weather != null and battle.weather.name == weather:
		return false
	var refused := refusal(battle, weather)
	if not refused.is_empty():
		battle.say(refused)
		return true
	var turns_on := (
		-1
		if PRIMAL.has(weather) or (by_ability and not battle.rules.ability_weather_ends)
		else (
			battle.config.weather_rock_turns
			if (user != null and ROCKS.has(weather) and user.active_item(battle) == ROCKS[weather])
			else battle.config.weather_turns
		)
	)
	if battle.weather != null:
		battle.weather.kill()
	battle.weather = make(battle, weather, turns_on)
	_BattleAnimate.play(battle, null, &"weathers", weather)
	if words.is_empty():
		battle.say(_words(battle, weather))
	else:
		battle.say(words, {"pokemon": user.name()}, user)
	_BattleField.tell_weather(battle)
	return true


## The words of the primal weather on that refuses `weather`; empty if
## none does (another primal one starts), as the reference's.
static func refusal(battle: WgBattle, weather: StringName) -> String:
	if battle.weather == null or battle.weather.is_dead() or PRIMAL.has(weather):
		return ""
	return PRIMAL.get(battle.weather.name, "")


## True if `weather` would start: not on already, not refused, as the
## reference's `weather_appliable?` (an ability's weather, the AI).
static func appliable(battle: WgBattle, weather: StringName) -> bool:
	return (
		(battle.weather == null or battle.weather.name != weather)
		and refusal(battle, weather).is_empty()
	)


## The weather on ends, with its words, and the effects on the field are
## told (`tell()`); nothing without one.
static func end(battle: WgBattle) -> void:
	var gone := battle.weather
	if gone == null:
		return
	battle.weather = null
	gone.kill()
	_say_ended(battle, gone.name)
	_BattleField.tell_weather(battle)


## True if `battler` holds a working Utility Umbrella and `weather` is the
## sun or the rain, primal or not: it does not feel it, as the main games.
## The item has no effect of its own.
static func sheltered(battle: WgBattle, battler: WgBattler, weather: StringName) -> bool:
	return FACTORS.has(weather) and battler.active_item(battle) == &"utility_umbrella"


## The game's effect goes with it.
func kill() -> void:
	super()
	if own != null:
		own.kill()


func mod1_multiplier(user: WgBattler, target: WgBattler, move: WgMove, _critical: bool) -> float:
	if not felt or (target != null and sheltered(current_battle, target, name)):
		return 1.0
	var own: Dictionary = OWN_FACTORS.get(name, {})
	if own.has(move.id) and (user == null or not sheltered(current_battle, user, name)):
		return float(own[move.id])
	var factors: Dictionary = FACTORS.get(name, {})
	return float(factors.get(move.type, 1.0))


## A primal weather keeps a move of its foiled type off each target, its
## words said (any category, as the reference's).
func on_move_prevention_target(
	battle: WgBattle, _user: WgBattler, _target: WgBattler, move: WgMove
) -> bool:
	var foiled: Array = FOILED.get(name, [])
	if not felt or foiled.is_empty() or move.type != foiled[0]:
		return false
	battle.say(foiled[1])
	return true


## Strong winds: a type super effective on a Flying type's Flying hits it
## normally.
func type_factor(type: StringName, defending: StringName) -> float:
	if name != &"strong_winds" or not felt or defending != &"flying":
		return -1.0
	var battle := current_battle
	if battle == null or battle.types.factor(type, [&"flying"]) <= 1.0:
		return -1.0
	return 1.0


## Strong winds: once a move but a status one reached its targets, its
## words if its type is super effective on the Flying type of one.
func on_post_accuracy_check(
	battle: WgBattle, _user: WgBattler, targets: Array[WgBattler], move: WgMove
) -> void:
	if (
		name != &"strong_winds"
		or not felt
		or move.category == WgMove.Category.STATUS
		or battle.types.factor(move.type, [&"flying"]) <= 1.0
		or not targets.any(func(target: WgBattler) -> bool: return target.has_type(&"flying"))
	):
		return
	battle.say("wg.battle.strong_winds.weakened")


func defense_multiplier(
	_user: WgBattler, target: WgBattler, _move: WgMove, stat: StringName
) -> float:
	var shield: Array = SHIELDS.get(name, [])
	if not felt or shield.is_empty() or stat != shield[0] or not target.has_type(shield[1]):
		return 1.0
	return SHIELD


func on_end_turn_event(battle: WgBattle) -> void:
	if name == &"strong_winds" and not battle.fighting().any(_has_winds_ability):
		if battle.weather == self:
			end(battle)
		return
	if turns > 0:
		turns -= 1
		if turns == 0:
			if battle.weather == self:
				end(battle)
			else:
				kill()
				_say_ended(battle, name)
			return
	if name in TURN_EFFECTS:
		var fighting := battle.fighting()
		_BattleAnimate.play(
			battle, fighting[0] if not fighting.is_empty() else null, &"effects", name
		)
	else:
		_BattleAnimate.play(battle, null, &"weathers", name)
	if felt and RAGING.has(name):
		battle.say(RAGING[name])
		_hurt_all(battle)


## True if the game registered an effect for `weather`.
static func _is_own(battle: WgBattle, weather: StringName) -> bool:
	return (
		battle.procedures != null and battle.procedures.effect_script(&"weather", weather) != null
	)


## The key said as `weather` starts; empty for one no one knows.
static func _words(battle: WgBattle, weather: StringName) -> String:
	return STARTED.get(weather, "wg.battle." + weather if _is_own(battle, weather) else "")


static func _say_ended(battle: WgBattle, weather: StringName) -> void:
	var words := _words(battle, weather)
	if not words.is_empty():
		battle.say(words + ".ended")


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
		or _is_sheltered(battler)
	)


## True if `battler` is out of reach where no weather gets (Dig), not in its
## ally's mouth (Commander).
static func _is_sheltered(battler: WgBattler) -> bool:
	var away := battler.effect(&"out_of_reach") as _OutOfReach
	return away != null and away.sheltered


## Each battler on the field it doesn't spare, by place: the player's
## side first, as the reference's.
## Why: The reference's order kept: Bulbapedia's and Poképédia's pages
## on the weather give no order for these blows.
func _hurt_all(battle: WgBattle) -> void:
	for battler in _by_place(battle.fighting()):
		if battle.is_over():
			return
		if spares(battle, battler):
			continue
		battle.say("wg.battle.%s.buffeted" % name, {"pokemon": battler.name()}, battler)
		@warning_ignore("integer_division")
		battle.hurt(battler, maxi(battler.max_hp / 16, 1))


## `battlers` by side, then by place.
static func _by_place(battlers: Array[WgBattler]) -> Array[WgBattler]:
	var sorted := battlers.duplicate()
	sorted.sort_custom(_before)
	return sorted


static func _before(one: WgBattler, other: WgBattler) -> bool:
	return one.side < other.side or (one.side == other.side and one.position < other.position)


static func _has_winds_ability(battler: WgBattler) -> bool:
	return battler.ability == WINDS_ABILITY
