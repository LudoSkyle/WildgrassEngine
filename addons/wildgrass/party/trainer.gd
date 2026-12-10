## The player as a trainer, as the reference keeps them: a boy's and a
## girl's identity, the one played giving the name and the id, and the
## badges won (the `trainer` config lists them). Drawn at a new game, kept
## by the save. `{player}` in a text says the name.
class_name WgTrainerService
extends RefCounted

## A badge was given or taken.
signal badges_changed

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")

## The boy's id is drawn below this.
const ID_RANGE := 0x3FFFFFFF
## The girl's id is the boy's xor this.
const GIRL_ID_MASK := 0x28F4AB4C
## What `shown_id()` keeps.
const SHOWN_ID_MODULO := 100000

## True when the girl is played.
var girl := false
var boy_name := ""
var girl_name := ""
var boy_id := 0
## Draws the id; seeded by a test.
var random := RandomNumberGenerator.new()
## The computer's time when the game was started, in seconds (Unix); 0:
## unknown (a game saved before the engine kept it).
var started := 0
## The computer's time now, in seconds; a test gives its own.
var now := func() -> int: return int(Time.get_unix_time_from_system())
## The computer's time zone, in minutes east of UTC; a test gives its own.
var time_zone := func() -> int: return int(Time.get_time_zone_from_system().get("bias", 0))

## The name of the one played.
var name: String:
	get:
		return girl_name if girl else boy_name
	set(value):
		if girl:
			girl_name = value
		else:
			boy_name = value

## The id of the one played.
var id: int:
	get:
		return (boy_id ^ GIRL_ID_MASK) if girl else boy_id

var _texts: _Texts
var _log: _Log
var _config: _ConfigRegistry
## The badges won, by id.
var _badges: Dictionary[StringName, bool] = {}
## The ids not in the config already logged.
var _unknown_logged: Dictionary[StringName, bool] = {}


func _init(logger: _Log, texts: _Texts, config_registry: _ConfigRegistry, hooks: _Hooks) -> void:
	_log = logger
	_texts = texts
	_config = config_registry
	texts.set_value(&"player", _player_text)
	hooks.add(&"story_term", &"wildgrass_trainer", _read_term)


func config() -> WgTrainerConfig:
	return _config.get_config(&"trainer") as WgTrainerConfig


## Gives the badge `id`; false, logged once, if the config does not list
## it. Given again, nothing changes.
func give_badge(id: StringName) -> bool:
	if not _is_listed(id):
		return false
	if not _badges.has(id):
		_badges[id] = true
		badges_changed.emit()
	return true


## Takes the badge `id` back; false, logged once, if the config does not
## list it.
func take_badge(id: StringName) -> bool:
	if not _is_listed(id):
		return false
	if _badges.erase(id):
		badges_changed.emit()
	return true


func has_badge(id: StringName) -> bool:
	return _badges.has(id)


## The badges won.
func badge_count() -> int:
	return _badges.size()


## The id as a trainer card shows it.
func shown_id() -> int:
	return id % SHOWN_ID_MODULO


## The day the game was started, in the computer's time zone: `day`,
## `month`, `year`; empty when unknown.
func started_date() -> Dictionary:
	if started <= 0:
		return {}
	var day := Time.get_datetime_dict_from_unix_time(started + int(time_zone.call()) * 60)
	return {"day": day["day"], "month": day["month"], "year": day["year"]}


func state() -> Dictionary:
	var won: Array[String] = []
	for id: String in config().badges:
		if _badges.has(StringName(id)):
			won.append(id)
	return {
		"girl": girl,
		"boy_name": boy_name,
		"girl_name": girl_name,
		"boy_id": boy_id,
		"started": started,
		"badges": won,
	}


## A saved game; one saved with no badges has none. A badge the config no
## longer lists is left out.
func restore(saved: Dictionary) -> void:
	girl = bool(saved.get("girl", false))
	boy_name = str(saved.get("boy_name", ""))
	girl_name = str(saved.get("girl_name", ""))
	boy_id = int(saved.get("boy_id", 0))
	started = int(saved.get("started", 0))
	_badges.clear()
	var won: Variant = saved.get("badges", [])
	for id: Variant in won if won is Array else []:
		if _is_listed(StringName(str(id))):
			_badges[StringName(str(id))] = true
	badges_changed.emit()


## The `save_summary` hook: a game's card shows the player's name, whether
## the girl is played, and the badges won.
func save_summary(summary: Dictionary, _slot: int) -> Dictionary:
	summary["name"] = name
	summary["girl"] = girl
	summary["badges"] = badge_count()
	return summary


func _player_text() -> String:
	return name


## `badge:<id>`: that badge won; `badges:<n>`: at least `n` badges.
func _read_term(read: Variant, term: String, _node: Node) -> Variant:
	if term.begins_with("badge:"):
		return has_badge(StringName(term.substr(6)))
	if term.begins_with("badges:") and term.substr(7).is_valid_int():
		return badge_count() >= term.substr(7).to_int()
	return read


func _is_listed(id: StringName) -> bool:
	if String(id) in config().badges:
		return true
	if not _unknown_logged.has(id):
		_unknown_logged[id] = true
		_log.warn(&"trainer", "no badge '%s' in the trainer config's badges" % id)
	return false


## A new trainer: a boy, the default names in the language shown, an id
## drawn, no badge, started now.
func reset() -> void:
	started = int(now.call())
	_badges.clear()
	badges_changed.emit()
	girl = false
	boy_name = _texts.label("wg.trainer.boy")
	girl_name = _texts.label("wg.trainer.girl")
	boy_id = random.randi_range(0, ID_RANGE - 1)
