## The game's values a list reads (feature 21): the timer, and the map,
## the money and the play time for a variable. The events service owns it;
## it holds the service weakly.
##
## The timer is RPG Maker's: started on a number of seconds, it counts down
## while the map plays (not under a battle nor a screen that stills the
## map), stops at 0 and stays on until stopped, and shows its minutes and
## seconds on the `timer` screen. The save keeps it.
extends RefCounted

## What a sum of frames may miss a whole second by.
const ROUNDING := 0.000001

## The layer its display goes on, under every screen: given by the engine;
## null, none is shown.
var layer: Node
## The timer's display while made: the scene of the screen `timer`, made the
## first time the timer shows, put on the layer but never on the screens'
## stack.
var display: WgTimerDisplay

var _service: WeakRef
var _timer_on := false
## Seconds left on the timer.
var _timer_left := 0.0
## The whole seconds the display shows; -1: none yet.
var _shown := -1


func _init(service: WgEventsService) -> void:
	_service = weakref(service)


## True while the timer counts (started, not stopped).
func is_timer_on() -> bool:
	return _timer_on


## The timer's whole seconds left, rounded down; it keeps its value once
## stopped, 0 if never started. A hair short counts: thirty frames of
## 1/30 s make one second, not 0.9999.
func timer_seconds() -> int:
	return floori(_timer_left + ROUNDING)


## Starts the timer on `seconds` (none below 0), and shows it.
func start_timer(seconds: int) -> void:
	_timer_on = true
	_timer_left = maxi(seconds, 0)
	_show()


## Stops the timer, its value kept, and hides it.
func stop_timer() -> void:
	_timer_on = false
	_show()


## Each frame the map plays (the events service's own `advance`): the
## timer counts down by `delta`, never below 0.
func advance_timer(delta: float) -> void:
	if not _timer_on:
		return
	_timer_left = maxf(_timer_left - maxf(delta, 0.0), 0.0)
	if timer_seconds() != _shown:
		_show()


## The timer as a dictionary JSON can hold: a part of the saved game.
func timer_state() -> Dictionary:
	return {"on": _timer_on, "seconds": _timer_left}


func restore_timer(saved: Dictionary) -> void:
	_timer_on = bool(saved.get("on", false))
	_timer_left = maxf(float(saved.get("seconds", 0.0)), 0.0)
	_show()


func reset_timer() -> void:
	restore_timer({})


# One return per case of a single match: a table would read worse.
# gdlint: disable=max-returns
## A value of the game (`WgEventSetVariables.Game`); 0 without what holds it.
func game_value(which: int) -> int:
	var events := _events()
	match which:
		WgEventSetVariables.Game.MAP_ID:
			var digits := String(events.maps.current_id).right(3)
			return int(digits) if digits.is_valid_int() else 0
		WgEventSetVariables.Game.MONEY:
			return events.money()
		WgEventSetVariables.Game.PLAY_TIME:
			return int(events.clock.seconds) if events.clock != null else 0
		WgEventSetVariables.Game.TIMER:
			return timer_seconds()
		WgEventSetVariables.Game.PARTY_SIZE:
			return events.party.size() if events.party != null else 0
		WgEventSetVariables.Game.STEPS:
			var walkers := events.walkers
			return (
				walkers.field_steps.steps if walkers != null and walkers.field_steps != null else 0
			)
		WgEventSetVariables.Game.SAVE_COUNT:
			return events.save.writes if events.save != null else 0
	events.report_unsupported("game value %d" % which)
	return 0


# gdlint: enable=max-returns


## The display shows the timer while it is on, its whole seconds; made the
## first time it is on.
func _show() -> void:
	_shown = timer_seconds() if _timer_on else -1
	if display == null or not is_instance_valid(display):
		if not _timer_on:
			return
		display = _make_display()
		if display == null:
			return
	display.visible = _timer_on
	if _timer_on:
		display.show_seconds(_shown)


func _make_display() -> WgTimerDisplay:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if layer == null or screens == null:
		return null
	var path := screens.scene_path(&"timer")
	var scene := (
		load(path) as PackedScene if not path.is_empty() and ResourceLoader.exists(path) else null
	)
	var node := scene.instantiate() if scene != null else null
	var made := node as WgTimerDisplay
	if made == null:
		events.log.error(&"events", "timer: no WgTimerDisplay at '%s'" % path)
		if node != null:
			node.free()
		return null
	made.config = events.walkers.config
	# Under every screen: a transition or a message covers it.
	layer.add_child(made)
	layer.move_child(made, 0)
	return made


func _events() -> WgEventsService:
	return _service.get_ref() as WgEventsService
