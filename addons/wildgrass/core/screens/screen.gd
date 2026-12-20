## Base of every screen the engine opens. Override the `_on_…` methods.
class_name WgScreen
extends Control

## Emitted once, when the screen closes.
signal closed

## Seconds the screen takes to show over the picture shown before it, and
## to go as it closes, mixed with what it uncovers: the reference's frozen
## screen and its transition. Counted in ticks of 1/60 s; nothing reaches
## the screens meanwhile. 0: at once. None opening over a screen hidden for
## it (the menu gone its own way), nor going while hidden or under another.
@export var crossfade := 0.0
## Seconds a screen opened over this one takes to go back to it, if it
## crossfades, instead of its own `crossfade` (Studio's menu: 8 ticks).
## Below 0: its own.
@export var crossfade_back := -1.0

## True: the map stands still while it is open, as under a scene of the
## reference (the menu, the bag, the party…): no event list, route or event
## starting by itself moves on, nor the screen's effects. False for what
## shows over the map: the message box, an item shown, a field move's bar,
## a map's transition.
var stills_map := true
## The name it was opened under.
var screen_name: StringName
## True: closing hides it and stops it, kept in the tree, instead of freeing
## it; `Wildgrass.screens.reopen()` shows it again. The message box is kept
## so, as the reference keeps one window for the whole scene.
var keep_on_close := false
## The engine's services (feature 0 bis), given by the registry before the
## screen enters the tree: a screen reads `services.party`, typed. Null for
## a screen opened by a registry made alone.
var services: WgServices

var _closed := false
## Given by the registry that opened it: takes the screen asked to close
## through a crossfade, the screen closed as it ends (`_close_now()`);
## false if none.
var _crossfade_close := Callable()
## Set while the crossfade takes it away: closed, not gone yet.
var _leaving := false
## Set by `take_quietly()` while `_on_input` runs.
var _quiet := false


## Called once as the game starts, its scene read: builds ahead what every
## opening would build (a look's fonts and frames), so the first opening is
## as fast as the next, with the engine's `services`.
static func _prepare(_services: WgServices) -> void:
	pass


## Called right after the screen is added, with the arguments given to `open()`.
func _on_open(_args: Dictionary) -> void:
	pass


## Called just before the screen is removed.
func _on_close() -> void:
	pass


## Input for the top screen only. Return true if handled.
func _on_input(_event: InputEvent) -> bool:
	return false


## True if `key` (`up`, `left`…, as the dialogue config names them) goes
## again while held, as the dialogue config's `repeating` says. Override to
## keep one from repeating (a key that turns a page).
func _repeats(_key: String) -> bool:
	return true


## Seconds `key`, held, waits before going again (x), then between two (y);
## zero: the dialogue config's `repeat_delay` and `repeat_interval`.
## Override for keys paced otherwise (Studio's choices: every 0.15 s).
func _repeat_pace(_key: String) -> Vector2:
	return Vector2.ZERO


## True if the pointer's right button and wheel are this screen's keys
## (feature 44): cancel, up and down, given to `_on_input()` as if pressed.
## Off by default; a screen that reads the pointer turns it on.
func _takes_pointer_keys() -> bool:
	return false


## The key the pointer's key `key` (`cancel`, `up`, `down`, or "" for
## none) is on this screen: itself; a row of choices turns the wheel into
## `left` and `right`; "" leaves it to Godot's controls.
func _pointer_key(key: String) -> String:
	return key


## True if a key this screen did not take goes to the screen beneath: a
## message held on screen, written and waiting for nothing (feature 29:
## the evolution's "is evolving!" over its screen, which cancel stops).
func _lets_input_through() -> bool:
	return false


## Takes the key `_on_input` is handling without the engine's sound for it.
func take_quietly() -> void:
	_quiet = true


func is_closed() -> bool:
	return _closed


## Closes the screen: at once, or once its crossfade ends (`crossfade`),
## `closed` emitted then; asked again meanwhile, nothing more.
func close() -> void:
	if _closed or _leaving:
		return
	_leaving = true
	if not (_crossfade_close.is_valid() and _crossfade_close.call(self)):
		_close_now()


func _close_now() -> void:
	_leaving = false
	if not _finish():
		return
	if keep_on_close:
		hide()
		process_mode = Node.PROCESS_MODE_DISABLED
	else:
		queue_free()


## A screen freed or removed from the tree without `close()` still closes.
func _exit_tree() -> void:
	_finish()


func _finish() -> bool:
	if _closed:
		return false
	_closed = true
	_on_close()
	closed.emit()
	return true
