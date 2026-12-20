## The bounce of the player's Pokémon choosing (feature 33), as the
## reference's: while its menu, its moves or its target show, its picture
## goes down 0 to 5 pixels and back, its bar up as far, `STEPS` steps over
## `LOOP` seconds, round and round on the screen's clock; stopped, both
## are back at their place. A picture something else moves (the screen
## playing) is let go, left where it is put. One for each Pokémon choosing.
extends RefCounted

## How far down the picture stands at each step; its bar, as far up.
const STEPS: Array[int] = [0, 1, 2, 3, 4, 5, 5, 4, 3, 2, 1, 0]
## One round, in seconds.
const LOOP := 1.2

var _screen: WgBattleScreen
var _own: WgBattler
var _picture: Sprite2D
var _bar: WgBattleBar
## Where the picture stood as it started, and where it was put last.
var _home := Vector2.ZERO
var _put := Vector2.ZERO
var _clock := 0.0


func _init(screen: WgBattleScreen, own: WgBattler) -> void:
	_screen = screen
	_own = own


## True while it bounces.
func is_bouncing() -> bool:
	return _screen.ticked.is_connected(_on_ticked)


## Starts bouncing from its first step; already bouncing, it goes on.
func start() -> void:
	if is_bouncing():
		return
	var slot := _screen._shown.find(_own)
	_picture = _screen._picture(slot) if slot >= 0 else null
	_bar = _screen._bar(slot) if slot >= 0 else null
	_home = _picture.position if _picture != null else Vector2.ZERO
	_put = _home
	_clock = 0.0
	_screen.ticked.connect(_on_ticked)
	_show(0)


## Stops bouncing: the picture and the bar back at their place.
func stop() -> void:
	_screen.ticked.disconnect(_on_ticked)
	_show(0)


## The step shown `seconds` into a round: one each tenth of a second, the
## last held to the round's end.
static func step_at(seconds: float) -> int:
	return int(fposmod(seconds, LOOP) * STEPS.size() / LOOP)


func _on_ticked(seconds: float) -> void:
	_clock += seconds
	_show(STEPS[step_at(_clock)])


func _show(lift: int) -> void:
	if _picture != null and (not is_instance_valid(_picture) or _picture.position != _put):
		_picture = null
	if _picture != null:
		_put = _home + Vector2(0.0, lift)
		_picture.position = _put
	if _bar != null and is_instance_valid(_bar):
		_bar.bounce = -lift
