## A picture puzzle's screen, in Godot's theme, as the reference's ruins
## puzzle: a picture cut into 4 × 4 pieces, scattered on the edge of a
## 6 × 6 frame, put back in its middle. The arrows move the cursor, the
## confirm key takes the piece under it or lays the one held on an empty
## cell, the cancel key gives up at once. Every piece in its place, the
## puzzle is won: its jingle, two seconds, then confirm or cancel closes
## it. `won` says how it ended.
##
## The pointer (feature 44) over a cell the arrows reach puts the cursor
## there at once, with the step's sound; a click there takes or lays a
## piece as confirm does; a click anywhere closes a puzzle won, waiting for
## a key. The right button is cancel, the wheel nothing.
##
## A game's scene extends it (`_show_*()`) and points
## `wildgrass/screens/picture_puzzle` to it. Opened with `picture`, a
## texture or a picture's path, and `random`, a `RandomNumberGenerator`
## to scatter the pieces with (a new one, seeded at random, by default); it reads the
## engine's `audio` and `dialogue` in its `services`.
class_name WgPicturePuzzleScreen
extends WgScreen

## Emitted each time the screen runs on (`advance()`), for its waits.
signal _ticked

## The pieces a side of the picture is cut into, and the cells a side of
## the frame holds: the pieces' square and a cell around it.
const SIDE := 4
const FRAME := SIDE + 2
## The reference's frame, at 60 a second.
const TICK := 1.0 / 60.0
## The waits after a step, and before a piece is taken or laid: the
## reference's 5 and 4 times 1.5 frames, in whole frames.
const STEP_WAIT := 7 * TICK
const HAND_WAIT := 6 * TICK
## The wait after the jingle of a puzzle won, before a key closes it.
const WON_WAIT := 120 * TICK
## The cursor's blinking while no piece is held, in frames: hidden from
## the 20th, shown again at the 41st.
const BLINK_HIDE := 20
const BLINK_PERIOD := 41
## Time sums meeting a wait's end within this are at it.
const TIME_SLACK := 0.000001
## Out of the frame: under the pointer, no cell.
const NO_CELL := Vector2i(-1, -1)

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## Where the frame's top left cell stands, and a cell's size: the
## reference's.
@export var frame_at := Vector2(88, 48)
@export var cell_size := 24

@export_group("Sounds")
## The named sounds (`audio` config) of a step without a piece and with
## one, of a piece taken (none, as the reference's) and laid, and the
## jingle of a puzzle won.
@export var step_sound := &"puzzle_step"
@export var carry_sound := &"puzzle_carry"
@export var take_sound := &""
@export var lay_sound := &"puzzle_lay"
@export var won_sound := &"puzzle_won"

## The picture cut into the pieces.
var picture: Texture2D
## The piece on each cell holding one: piece `i` is the picture's square
## of column `i / SIDE` and row `i % SIDE`, its place the cell
## (`i / SIDE + 1`, `i % SIDE + 1`).
var cells: Dictionary[Vector2i, int] = {}
## The cell the cursor is on, and the piece held there; -1, none.
var cursor := Vector2i.ZERO
var held := -1
## Whether every piece was put back.
var won := false
## Whether the cursor shows, blinking while no piece is held.
var cursor_shown := true

var _busy := false
var _waiting_key := false
var _blink := 0
var _clock := 0.0
var _frames := 0.0


func _on_open(args: Dictionary) -> void:
	picture = _picture_of(args.get("picture"))
	var random := args.get("random") as RandomNumberGenerator
	scatter(random if random != null else RandomNumberGenerator.new())
	_show_pieces()
	_show_cursor()
	_Pointer.listen_at(_Pointer.cover(self), _point_at_place, _click_at_place)


func _process(delta: float) -> void:
	advance(delta)


## Runs the screen `delta` seconds on: its waits, and, between them, the
## cursor's blinking a frame at a time.
func advance(delta: float) -> void:
	_clock += delta
	if not _busy and held < 0 and not won:
		_frames += delta
		while _frames >= TICK - TIME_SLACK:
			_frames -= TICK
			_blink_on()
	_ticked.emit()


## The pieces put on the frame's edge as the reference does: each one, in
## order, on a free cell of the left column, the right one or the top row
## between them, the three drawn alike, then the cell drawn in it.
func scatter(random: RandomNumberGenerator) -> void:
	cells.clear()
	for piece in SIDE * SIDE:
		while true:
			var cell := Vector2i.ZERO
			match random.randi_range(0, 2):
				0:
					cell = Vector2i(0, random.randi_range(0, FRAME - 1))
				1:
					cell = Vector2i(FRAME - 1, random.randi_range(0, FRAME - 1))
				_:
					cell = Vector2i(random.randi_range(0, SIDE - 1) + 1, 0)
			if not cells.has(cell):
				cells[cell] = piece
				break


## The cell piece `piece` belongs on.
static func place_of(piece: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(piece / SIDE + 1, piece % SIDE + 1)


## Whether every piece lies on its place.
func is_solved() -> bool:
	for piece in SIDE * SIDE:
		if cells.get(place_of(piece), -1) != piece:
			return false
	return true


## Whether the cursor may step from `from` by `step`, as the reference's:
## down to the bottom row only from the two side columns, and neither left
## nor right along it.
static func can_step(from: Vector2i, step: Vector2i) -> bool:
	var to := from + step
	if to.x < 0 or to.y < 0 or to.x >= FRAME or to.y >= FRAME:
		return false
	if step.y > 0 and to.y == FRAME - 1:
		return from.x == 0 or from.x == FRAME - 1
	return step.x == 0 or from.y != FRAME - 1


func _on_input(event: InputEvent) -> bool:
	take_quietly()
	var dialogue := services.dialogue
	if _waiting_key:
		if dialogue.is_action(event, "confirm") or dialogue.is_action(event, "cancel"):
			_waiting_key = false
			close()
		return true
	if _busy or won:
		return true
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "confirm"):
		_hand()
	elif dialogue.is_action(event, "left"):
		_step(Vector2i.LEFT)
	elif dialogue.is_action(event, "right"):
		_step(Vector2i.RIGHT)
	elif dialogue.is_action(event, "up"):
		_step(Vector2i.UP)
	elif dialogue.is_action(event, "down"):
		_step(Vector2i.DOWN)
	return true


func _takes_pointer_keys() -> bool:
	return true


func _pointer_key(key: String) -> String:
	return key if key == "cancel" else ""


## The pointer over `cell`: the cursor there at once, with the step's
## sound, if the arrows reach it and the screen takes keys.
func point_at(cell: Vector2i) -> void:
	if not _pointable(cell) or cell == cursor:
		return
	_sound(step_sound if held < 0 else carry_sound)
	cursor = cell
	if held < 0:
		_blink = 0
		cursor_shown = true
	_show_cursor()


## A click on `cell`: the cursor there, a piece taken or laid there; a
## puzzle won closed, wherever the click.
func click_on(cell: Vector2i) -> void:
	if _waiting_key:
		_waiting_key = false
		close()
	elif _pointable(cell):
		point_at(cell)
		_hand()


## The cell at `at` on the screen; `NO_CELL` out of the frame.
func cell_at(at: Vector2) -> Vector2i:
	var cell := Vector2i(((at - frame_at) / cell_size).floor())
	var inside := cell.x >= 0 and cell.y >= 0 and cell.x < FRAME and cell.y < FRAME
	return cell if inside else NO_CELL


## True if the pointer may put the cursor on `cell`: a cell the arrows
## reach (none of the bottom row's middle), while a key is taken.
func _pointable(cell: Vector2i) -> bool:
	if cell == NO_CELL or _busy or won:
		return false
	return cell.y != FRAME - 1 or cell.x == 0 or cell.x == FRAME - 1


func _point_at_place(at: Vector2) -> void:
	point_at(cell_at(at))


func _click_at_place(at: Vector2) -> void:
	click_on(cell_at(at))


## No key goes again while held, as the reference's.
func _repeats(_key: String) -> bool:
	return false


## Steps the cursor by `step` if it may: its sound, then, the wait over,
## the cursor (and the piece held) on the new cell, as the reference's.
func _step(step: Vector2i) -> void:
	if not can_step(cursor, step):
		return
	_busy = true
	_sound(step_sound if held < 0 else carry_sound)
	await _wait(STEP_WAIT)
	cursor += step
	if held < 0:
		_blink = 0
		cursor_shown = true
	_show_cursor()
	_busy = false


## Takes the piece under the cursor, or lays the one held on an empty cell.
func _hand() -> void:
	if held < 0 and not cells.has(cursor) or held >= 0 and cells.has(cursor):
		return
	_busy = true
	await _wait(HAND_WAIT)
	if held < 0:
		held = cells[cursor]
		cells.erase(cursor)
		_sound(take_sound)
		_blink = 0
		cursor_shown = true
	else:
		cells[cursor] = held
		held = -1
		_sound(lay_sound)
	_show_pieces()
	_show_cursor()
	_busy = false
	if is_solved():
		_win()


func _win() -> void:
	won = true
	_sound(won_sound)
	await _wait(WON_WAIT)
	_waiting_key = true


func _blink_on() -> void:
	_blink += 1
	if _blink >= BLINK_PERIOD:
		_blink = 0
	if _blink == BLINK_HIDE:
		_set_shown(false)
	elif _blink == 0:
		_set_shown(true)


func _set_shown(shown: bool) -> void:
	if cursor_shown != shown:
		cursor_shown = shown
		_show_cursor()


## Waits `seconds` of the screen's time.
func _wait(seconds: float) -> void:
	var until := _clock + seconds
	while _clock < until - TIME_SLACK:
		await _ticked


func _sound(role: StringName) -> void:
	if services.audio != null and not role.is_empty():
		services.audio.play(role)


static func _picture_of(given: Variant) -> Texture2D:
	if given is Texture2D:
		return given
	var path := str(given) if given != null else ""
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var image := Image.load_from_file(path) if FileAccess.file_exists(path) else null
	return ImageTexture.create_from_image(image) if image != null else null


## Overridden by a look: shows the pieces on their cells and the one held.
func _show_pieces() -> void:
	queue_redraw()


## Overridden by a look: shows the cursor on `cursor`, holding `held` or
## not, shown or hidden (`cursor_shown`).
func _show_cursor() -> void:
	queue_redraw()


## Godot's theme: the frame's cells, the middle square marked; each piece
## its square of the picture, the one held over its cell; the cursor
## framed while shown.
func _draw() -> void:
	var size := Vector2.ONE * cell_size
	for row in FRAME:
		for column in FRAME:
			var box := Rect2(frame_at + Vector2(column, row) * cell_size, size)
			var inside := column > 0 and row > 0 and column <= SIDE and row <= SIDE
			draw_rect(box, Color(0.35, 0.3, 0.25) if inside else Color(0.2, 0.2, 0.2))
			draw_rect(box, Color(0, 0, 0, 0.4), false)
	for cell: Vector2i in cells:
		_draw_piece(cells[cell], cell)
	if held >= 0:
		_draw_piece(held, cursor)
	if cursor_shown:
		var frame := Rect2(frame_at + Vector2(cursor) * cell_size, size).grow(1)
		draw_rect(frame.grow(1), Color.BLACK, false)
		draw_rect(frame, Color.YELLOW if held >= 0 else Color.WHITE, false)


func _draw_piece(piece: int, cell: Vector2i) -> void:
	if picture == null:
		return
	var square := Vector2(place_of(piece) - Vector2i.ONE) * cell_size
	draw_texture_rect_region(
		picture,
		Rect2(frame_at + Vector2(cell) * cell_size, Vector2.ONE * cell_size),
		Rect2(square, Vector2.ONE * cell_size)
	)
