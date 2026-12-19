## How the reference paces a window of choices (feature 27): up and down
## rest a while after each move, confirm and cancel taken meanwhile; and the
## screens' choices (the bag's, the party's) take no key at all for a while
## once they show. Shared by those screens' frame and the message box.
extends RefCounted

## No key taken this long once a screen's choices show (the reference's
## `display_choice`; the message box's choices do not wait).
const WAIT := 0.25
## Up and down rest this long after each move (the reference's choice
## window's `cool_down`).
const REST := 0.15

var _wait := 0.0
var _rest := 0.0


## Choices shown: no key taken for `wait` seconds, no rest yet.
func start(wait := 0.0) -> void:
	_wait = wait
	_rest = 0.0


func advance(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	_rest = maxf(_rest - delta, 0.0)


## True while no key is taken.
func is_waiting() -> bool:
	return _wait > 0.0


## True if up or down may move the cursor now, the wait aside; the rest
## starts then. A key held and `repeated` moves it whatever is left of the
## rest: it goes again every `REST` (`pace()`), as the reference moves a
## held key once each rest is over.
func take_move(repeated := false) -> bool:
	if _rest > 0.0 and not repeated:
		return false
	_rest = REST
	return true


## Up and down, held, go again after `REST`, then every `REST`; zero for
## other keys (the dialogue config's pace).
static func pace(key: String) -> Vector2:
	return Vector2(REST, REST) if key in ["up", "down"] else Vector2.ZERO
