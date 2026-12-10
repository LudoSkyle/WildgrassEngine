## The party balls on Studio's battle screen (feature 33, step 9), drawn as
## the reference's: each side's window (`battle/ball_win_actor`, a foe's
## `battle/ball_win_enemy`) with its six balls (`battle/ball_normal`,
## `_sick` with a status, `_dead` fainted, `_null` none), 14 apart. The
## player's come in with the battle's first words, in a wild battle too,
## and again as the player chooses; they go once the player has chosen. A
## trainer's come and go with them; a wild foe's are never seen. Each
## slides in 0.2 s from its side's edge, a whole pixel at a time.
extends WgBattlePartyBalls

const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## Where each side's window stands: the player's, a trainer's.
const PLACES: Array[Vector2] = [Vector2(0, 173), Vector2(227, 48)]
## The first ball in its window, and from one to the next.
const FIRST_BALL: Array[Vector2] = [Vector2(3, -3), Vector2(7, -3)]
const BALL_GAP := 14
const SLIDE_SECONDS := 0.2
const BALL_PICTURES: Dictionary[StringName, String] = {
	&"none": "battle/ball_null",
	&"fainted": "battle/ball_dead",
	&"status": "battle/ball_sick",
	&"fine": "battle/ball_normal",
}

var _frame: _Frame
var _windows: Array[TextureRect] = []
## Whether each side's are in, and since when on the screen's clock.
var _in: Array[bool] = [false, false]
var _since: Array[float] = [-INF, -INF]


## Builds each side's window and balls with `frame`, the screen's.
func setup(frame: _Frame) -> void:
	_frame = frame
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in 2:
		var window := frame.sprite(
			self, "battle/ball_win_enemy" if side == 1 else "battle/ball_win_actor", PLACES[side]
		)
		window.name = "Foe" if side == 1 else "Own"
		for at in 6:
			var ball := frame.sprite(window, "", FIRST_BALL[side] + Vector2(BALL_GAP * at, 0))
			ball.name = "Ball%d" % at
		_windows.append(window)


func begin(on: WgBattleScreen) -> void:
	screen = on
	on.ticked.connect(func(_seconds: float) -> void: _place())
	choosing(true)


func choosing(on: bool) -> void:
	for side in 2:
		var states := _ScreenTrainer.ball_states(screen.battle, side)
		for at in 6:
			var ball := _windows[side].get_child(at) as TextureRect
			ball.texture = _frame.picture(BALL_PICTURES[states[at]])
		var going := on and (side == 0 or _BattleTrainer.has_trainer(screen.battle))
		if going != _in[side]:
			_in[side] = going
			_since[side] = screen.clock
	_place()


## Each side's window on its way, as the reference's discreet move.
func _place() -> void:
	for side in 2:
		var window := _windows[side]
		var off := screen.size.x if side == 1 else -window.size.x
		var passed := screen.clock - _since[side]
		var t := 1.0 if passed >= SLIDE_SECONDS - screen.EPSILON else passed / SLIDE_SECONDS
		var shown := t if _in[side] else 1.0 - t
		window.position.x = int(lerpf(off, PLACES[side].x, shown))
