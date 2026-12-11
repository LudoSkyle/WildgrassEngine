## The hour of the game, the player's clock or an hour of its own, and the
## moments of the day it falls in: their tint and light, and the tone of the
## screen of the set of tones chosen.
class_name WgDaytimeService
extends RefCounted

## The hour crossed a mark of another moment.
signal moment_changed(old: StringName, new: StringName)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")

## The shader globals it keeps up to date.
const TINT_GLOBAL := &"day_tint"
const LIGHT_GLOBAL := &"night_light"
## How long a set's tone takes to change at a mark, as the reference: 20
## ticks.
const TONE_SECONDS := 20.0 / 60.0

## The story whose flags say the moment (`moment_flags`), given by the
## engine.
var story: WgStoryService:
	set(value):
		story = value
		if story != null and not story.is_connected(&"restored", _on_story_restored):
			story.connect(&"restored", _on_story_restored)
@warning_ignore("shadowed_global_identifier") var log: _Log
## An hour that wins over the others, 0 to 24; -1: none. Not saved.
var forced_hour := -1.0
## Minutes that win over `minutes()`; -1: none. Not saved: tests, debug.
var forced_minutes := -1.0
## How much of the tint and light show, 0 to 1: a scene's tone of the screen
## replaces them while it lasts (`Wildgrass.screen`).
var tint_share := 1.0
## Keeps `day_tint` and `night_light` up to date; set once they are declared.
var updates_shader_globals := false
## What tints the maps outside, under the maps' host.
var canvas_modulate: CanvasModulate
## The set of tones of the screen chosen (`tone_sets`), kept in the save;
## empty: none. A set the config has not is refused, logged.
var tone_set: StringName = &"":
	set(value):
		if not value.is_empty() and not config().tone_sets.has(String(value)):
			log.error(&"daytime", "no set of tones %s" % value)
			return
		tone_set = value

## The moment whose flags are set.
var _flagged: StringName = &""

var _config: _ConfigRegistry
## The game's own time, in minutes since day 0 at midnight.
var _minutes := -1.0
var _moment: StringName = &""
var _maps: WgMapsService
## The tone shown, the one it goes from and to, the seconds left to get
## there; the map it was shown on (another: shown at once).
var _tone_shown := Vector4.ZERO
var _tone_from := Vector4.ZERO
var _tone_to := Vector4.ZERO
var _tone_left := 0.0
var _toned_map: WgMap
var _tone_at_once := true


func _init(logger: _Log, config_registry: _ConfigRegistry, hooks: _Hooks) -> void:
	log = logger
	_config = config_registry
	hooks.add(&"story_term", &"wildgrass_daytime", _story_term)


func config() -> WgDaytimeConfig:
	return _config.get_config(&"daytime") as WgDaytimeConfig


## The hour, 0 to 24: 18.5 at half past six.
func hour() -> float:
	if forced_hour >= 0.0:
		return fmod(forced_hour, 24.0)
	if config().source == "game":
		return fmod(_game_minutes() / 60.0, 24.0)
	var now := Time.get_time_dict_from_system()
	return now["hour"] + now["minute"] / 60.0 + now["second"] / 3600.0


## The game's time in minutes, never going back while it runs: the game's
## own minutes (`game`: paused with the game), else the player's clock's
## since 1970 (`real`: they go on while the game is shut). What grows on the
## game's time counts them (berry trees, feature 28).
func minutes() -> float:
	if forced_minutes >= 0.0:
		return forced_minutes
	if config().source == "game":
		return _game_minutes()
	return Time.get_unix_time_from_system() / 60.0


## The days gone by since the game started (`game`), else the day of the year
## from 1.
func day() -> int:
	if config().source == "game":
		return int(_game_minutes() / 1440.0)
	var today := Time.get_date_dict_from_system()
	var first := Time.get_unix_time_from_datetime_dict(
		{"year": today["year"], "month": 1, "day": 1}
	)
	return int((Time.get_unix_time_from_datetime_dict(today) - first) / 86400.0) + 1


## 0 for Monday to 6 for Sunday.
func weekday() -> int:
	if config().source == "game":
		return day() % 7
	return (int(Time.get_date_dict_from_system()["weekday"]) + 6) % 7


## Tints the maps outside: the current map's, under the maps' host.
func follow(maps: WgMapsService) -> void:
	_maps = maps


## Declares the shader globals the project does not.
static func declare_shader_globals() -> void:
	if not ProjectSettings.has_setting("shader_globals/" + TINT_GLOBAL):
		RenderingServer.global_shader_parameter_add(
			TINT_GLOBAL, RenderingServer.GLOBAL_VAR_TYPE_COLOR, Color.WHITE
		)
	if not ProjectSettings.has_setting("shader_globals/" + LIGHT_GLOBAL):
		RenderingServer.global_shader_parameter_add(
			LIGHT_GLOBAL, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0
		)


## True while the day and night are on: always, unless the config's
## `on_flag` names a story flag that is off.
func is_on() -> bool:
	var flag := config().on_flag
	return flag.is_empty() or story == null or story.has(StringName(flag))


## The tint of the maps now: the moment's times the current map's shade
## outside, white inside or with the day and night off.
func map_tint() -> Color:
	var map: WgMap = _maps.current if _maps != null else null
	if map == null or not map.outside or not is_on():
		return Color.WHITE
	return Color.WHITE.lerp(tint() * map.shade, clampf(tint_share, 0.0, 1.0))


## The tone of the screen now, under a scene's: the set's outside, none
## inside; it goes as a scene's tone comes (`tint_share`).
func map_tone() -> Vector4:
	return _tone_shown * clampf(tint_share, 0.0, 1.0)


## The light of lights now: the moment's outside, 0 inside.
func map_light() -> float:
	var map: WgMap = _maps.current if _maps != null else null
	if map == null or not map.outside or not is_on():
		return 0.0
	return light() * clampf(tint_share, 0.0, 1.0)


## Moves the game's own hour on by `delta` seconds of the game clock, tints
## the maps, and tells when the moment changes.
func advance(delta: float) -> void:
	if config().source == "game":
		_minutes = _game_minutes() + maxf(delta, 0.0) * config().minutes_per_second
	_apply()
	_tone_toward(delta)
	var now := moment()
	_flag_moment(now)
	if now != _moment:
		var old := _moment
		_moment = now
		if not old.is_empty():
			moment_changed.emit(old, now)


## Sets the story flags of moment `now` (`moment_flags`), those of the
## other moments cleared, and its values (`moment_values`); once a moment,
## again after the story is restored or the day and night turned on.
func _flag_moment(now: StringName) -> void:
	var flags: Dictionary = config().moment_flags
	if story == null or not is_on():
		_flagged = &""
		return
	if now == _flagged:
		return
	_flagged = now
	var on: Array = flags.get(String(now), [])
	for other: Variant in flags:
		for flag: Variant in flags[other]:
			story.clear_flag(StringName(str(flag)))
	for flag: Variant in on:
		story.set_flag(StringName(str(flag)))
	var values: Dictionary = config().moment_values.get(String(now), {})
	for value_name: Variant in values:
		story.set_value(StringName(str(value_name)), values[value_name])


func _on_story_restored() -> void:
	_flagged = &""


## The moment of the last mark reached at `at`.
func moment(at := -1.0) -> StringName:
	return StringName(str(_between(at)[0][1]))


## The tint at `at`, gliding between two marks.
func tint(at := -1.0) -> Color:
	var marks := _between(at)
	var moments := config().moments
	var from := WgDaytimeConfig.color_of(moments[marks[0][1]].get("tint", Color.WHITE))
	var to := WgDaytimeConfig.color_of(moments[marks[1][1]].get("tint", Color.WHITE))
	return from.lerp(to, marks[2])


## The strength of lights at `at`, 0 to 1, gliding between two marks.
func light(at := -1.0) -> float:
	var marks := _between(at)
	var moments := config().moments
	return lerpf(
		float(moments[marks[0][1]].get("light", 0.0)),
		float(moments[marks[1][1]].get("light", 0.0)),
		marks[2]
	)


## The tone of the set chosen at `at`: the last mark's, or gliding minute by
## minute to the next (`glide`); none without a set.
func tone(at := -1.0) -> Vector4:
	var chosen: Dictionary = config().tone_sets.get(String(tone_set), {})
	var marks: Array = chosen.get("tones", [])
	if marks.is_empty():
		return Vector4.ZERO
	var time := _time_of(at)
	if chosen.get("glide", false):
		time = floorf(time * 60.0) / 60.0
	var between := _around(marks, time)
	var progress: float = between[2] if chosen.get("glide", false) else 0.0
	return (between[0][1] as Vector4).lerp(between[1][1], progress)


## Moves the tone shown toward the set's, over `TONE_SECONDS` once it
## changes; at once on another map, a new game or a game loaded.
func _tone_toward(delta: float) -> void:
	var map: WgMap = _maps.current if _maps != null else null
	var target := tone() if map != null and map.outside and is_on() else Vector4.ZERO
	if _tone_at_once or map != _toned_map:
		_tone_at_once = false
		_toned_map = map
		_tone_to = target
		_tone_left = 0.0
	elif target != _tone_to:
		_tone_from = _tone_shown
		_tone_to = target
		_tone_left = TONE_SECONDS
	_tone_left = maxf(_tone_left - delta, 0.0)
	_tone_shown = _tone_to.lerp(_tone_from, _tone_left / TONE_SECONDS)


func _apply() -> void:
	var color := map_tint()
	if _maps != null and is_instance_valid(_maps.host):
		if not is_instance_valid(canvas_modulate):
			canvas_modulate = CanvasModulate.new()
			_maps.host.add_child(canvas_modulate)
		elif canvas_modulate.get_parent() != _maps.host:
			# A game gave its own host (a SubViewport's): the tint goes with it.
			canvas_modulate.reparent(_maps.host, false)
		canvas_modulate.color = color
	if updates_shader_globals:
		_set_shader_globals(color, map_light())


func _set_shader_globals(color: Color, strength: float) -> void:
	RenderingServer.global_shader_parameter_set(TINT_GLOBAL, color)
	RenderingServer.global_shader_parameter_set(LIGHT_GLOBAL, strength)


## The game's own time: a part of the saved game.
## The game's own time and its set of tones: a part of the saved game.
func state() -> Dictionary:
	return {"minutes": _game_minutes(), "tone_set": String(tone_set)}


func restore(saved: Dictionary) -> void:
	_minutes = maxf(float(saved.get("minutes", config().start_hour * 60.0)), 0.0)
	tone_set = &""
	tone_set = StringName(str(saved.get("tone_set", config().tone_set)))
	_tone_at_once = true


## A new game: its own hour at `start_hour`, the config's set of tones.
func reset() -> void:
	_minutes = config().start_hour * 60.0
	tone_set = StringName(config().tone_set)
	_tone_at_once = true


func _game_minutes() -> float:
	if _minutes < 0.0:
		_minutes = config().start_hour * 60.0
	return _minutes


## The moments' marks before and after `at` and how far between them,
## [from, to, progress]: the set of tones' own marks, else `keys`.
func _between(at: float) -> Array:
	var chosen: Dictionary = config().tone_sets.get(String(tone_set), {})
	return _around(chosen.get("keys", config().keys), _time_of(at))


## The hour `at`, else now, from 0 to 24.
func _time_of(at: float) -> float:
	return fmod(fmod(hour() if at < 0.0 else at, 24.0) + 24.0, 24.0)


## The marks of `keys` before and after `time` and how far between them,
## [from, to, progress]; the day goes round.
func _around(keys: Array, time: float) -> Array:
	var after := 0
	while after < keys.size() and float(keys[after][0]) <= time:
		after += 1
	var from: Array = (
		keys[after - 1] if after > 0 else [float(keys.back()[0]) - 24.0, keys.back()[1]]
	)
	var to: Array = keys[after] if after < keys.size() else [float(keys[0][0]) + 24.0, keys[0][1]]
	var start := float(from[0])
	var span := float(to[0]) - start
	var progress := (time - start) / span if span > 0.0 else 0.0
	return [from, to, clampf(progress, 0.0, 1.0)]


## `time:<moment>` in a story condition.
func _story_term(read: Variant, term: String, _node: Node) -> Variant:
	if read != null or not term.begins_with("time:"):
		return read
	return moment() == StringName(term.substr(5))
