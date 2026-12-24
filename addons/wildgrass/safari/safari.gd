## A visit to a Safari Zone (feature 53): the Safari Balls it gives, the
## steps it lasts, its end. While it is on, every wild battle is a Safari
## one (`WgBattlesService.start_wild()`). It ends at its last step, or once
## the battle in which its last ball was thrown is over: the balls left of
## those given are taken back, the `safari` config's `end_text` is said and
## the player goes to its exit. The price is the game's business, in its
## gate's event. `Wildgrass.safari`.
class_name WgSafariService
extends RefCounted

## A visit began.
signal entered
## A visit is over, the player at the exit: its last step taken (`steps`),
## its last ball thrown (`balls`), or left before (`left`).
signal ended(reason: StringName)

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## Holds the config's `mode_variable`; null: none.
var story: WgStoryService
## Says the end; null: unsaid.
var dialogue: WgDialogueService
## The events a visit's end stops. Held weakly: they lead back here.
var events: WgEventsService:
	get:
		return _events.get_ref() if _events != null else null
	set(value):
		_events = weakref(value) if value != null else null

var _config: _ConfigRegistry
var _bag: _Bag
var _maps: _Maps
var _events: WeakRef
var _on := false
## The steps left; -1: no limit.
var _steps := -1
## The balls given, and the player's own as the visit began.
var _given := 0
var _own := 0
## Why the visit ends, not played yet (`play()`); empty: it goes on.
var _ending: StringName = &""


func _init(logger: _Log, config: _ConfigRegistry, hooks: _Hooks, bag: _Bag, maps: _Maps) -> void:
	log = logger
	_config = config
	_bag = bag
	_maps = maps
	# A method, not a lambda: a lambda would keep this service alive.
	hooks.add(&"blacked_out", &"wildgrass_safari", _blacked_out)


func config() -> WgSafariConfig:
	return _config.get_config(&"safari") as WgSafariConfig


## Begins a visit: `balls` Safari Balls given, `steps` steps to walk (0: no
## limit); below 0, the config's. False, logged, during a visit, or if the
## bag cannot take the balls.
func enter(balls := -1, steps := -1) -> bool:
	if _on:
		log.warn(&"safari", "a visit is under way: leave() first")
		return false
	var given := config().balls if balls < 0 else balls
	var limit := config().steps if steps < 0 else steps
	var own := _bag.count(_ball())
	if given > 0 and not _bag.add(_ball(), given):
		log.warn(&"safari", "no visit: the bag cannot take %d of '%s'" % [given, _ball()])
		return false
	_own = own
	_given = given
	_steps = limit if limit > 0 else -1
	_ending = &""
	_on = true
	_write_mode(config().mode_number)
	entered.emit()
	return true


## Ends the visit at once, unsaid, the player where they stand: the balls
## left of those given are taken back. False with no visit.
func leave() -> bool:
	if not _on:
		return false
	_close()
	ended.emit(&"left")
	return true


func is_on() -> bool:
	return _on


## True while every wild battle is a Safari one: during a visit, or while
## the config's `mode_variable`, set by the game, is at its `mode_number`.
func in_zone() -> bool:
	var named := StringName(config().mode_variable)
	if _on or story == null or named.is_empty():
		return _on
	return int(story.value(named)) == config().mode_number


## The steps left; -1 for no limit, 0 with no visit.
func steps_left() -> int:
	return _steps if _on else 0


## The balls left of those given; 0 with no visit.
func balls_left() -> int:
	return clampi(_bag.count(_ball()) - _own, 0, _given) if _on else 0


## A step of the player ended (`traveller_stepped`): one `counted` is one
## fewer left; at the last, the visit ends (`play()`).
func step(counted: bool) -> void:
	if not _on or not counted or _steps <= 0:
		return
	_steps -= 1
	if _steps == 0 and _ending.is_empty():
		_ending = &"steps"


## A wild battle is over, a coroutine: no ball left, the visit ends.
func battled() -> void:
	if _on and balls_left() == 0:
		_ending = &"balls"
		await play()


## True while the visit's end waits to be played.
func has_ended() -> bool:
	return not _ending.is_empty()


## Plays the visit's end, a coroutine: the balls taken back, the end said,
## the player sent to the exit, if the config has one, through a fade, the
## event list under way stopped. True if so.
func play() -> bool:
	if _ending.is_empty():
		return false
	var reason := _ending
	_close()
	if dialogue != null and not config().end_text.is_empty():
		await dialogue.say(config().end_text)
		# The game quitting closes the message too: no frame comes, and no
		# transfer starts on what is being freed.
		await (Engine.get_main_loop() as SceneTree).process_frame
	if _maps.has_map(StringName(config().exit_map)):
		_stop_events()
		await _maps.transfer(
			StringName(config().exit_map), config().exit_cell, Vector2i.DOWN, &"fade"
		)
	elif not config().exit_map.is_empty():
		log.warn(&"safari", "no map '%s' to leave to: the player stays" % config().exit_map)
	ended.emit(reason)
	return true


## The `safari` part of a saved game.
func state() -> Dictionary:
	return {"on": _on, "steps": _steps, "given": _given, "own": _own, "ending": String(_ending)}


func restore(saved: Dictionary) -> void:
	_on = bool(saved.get("on", false))
	_steps = int(saved.get("steps", -1))
	_given = int(saved.get("given", 0))
	_own = int(saved.get("own", 0))
	_ending = StringName(str(saved.get("ending", ""))) if _on else &""


## A new game: no visit.
func reset() -> void:
	restore({})


func _ball() -> StringName:
	return StringName(config().ball)


## The config's `mode_variable`, if it has one, at `number`.
func _write_mode(number: int) -> void:
	if story != null and not config().mode_variable.is_empty():
		story.set_value(StringName(config().mode_variable), number)


## The visit off, its balls taken back.
func _close() -> void:
	var left := balls_left()
	if left > 0:
		_bag.remove(_ball(), left)
	_write_mode(0)
	reset()


## The player blacked out (poison, or a battle lost): sent back out of the
## zone, their visit over.
func _blacked_out(_battle: Variant) -> void:
	leave()


## As a defeat: the list under way goes no further where the player is sent.
func _stop_events() -> void:
	if events == null:
		return
	events.sent_back += 1
	if events.main != null and events.main.is_running():
		events.main.finish()
