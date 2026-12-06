## Base of every screen the engine opens. Override the `_on_…` methods.
class_name WgScreen
extends Control

## Emitted once, when the screen closes.
signal closed

## The name it was opened under.
var screen_name: StringName
## True: closing hides it and stops it, kept in the tree, instead of freeing
## it; `Wildgrass.screens.reopen()` shows it again. The message box is kept
## so, as the reference keeps one window for the whole scene.
var keep_on_close := false

var _closed := false
## The engine's services (feature 0 bis), given by the registry before the
## screen enters the tree: a screen reads `services.party`, typed. Null for
## a screen opened by a registry made alone.
var services: WgServices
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


func close() -> void:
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
