## Voltorb Flip's screen, in Godot's theme, as the reference's: a board of
## 5 × 5 cards face down, each a Voltorb or worth 1 to 3 points, each column
## and row telling its points and its Voltorbs. A card turned multiplies the
## round's coins; a Voltorb loses them. Every card worth 2 or 3 turned, the
## round is won, its coins paid and the level up; leaving a round pays its
## coins. The memo marks the cards face down. A frame goes as the
## reference's: the cards turning, then the cursor moving, then the coins
## rolling, then the game's step, then the keys, each holding the next ones.
## The pointer moves the cursor onto a card, a memo row or the quit button;
## a click there does what confirm does, read with the keys; the right
## button is cancel (feature 44).
##
## A game's scene extends it (`_show()`) and points
## `wildgrass/screens/voltorb_flip` to it. Opened with `coins`, the story
## value holding the player's coins (`coins` by default), and `random`, a
## `RandomNumberGenerator` to draw the boards with (a new one by default);
## it reads the engine's `story`, `audio`, `dialogue` and `texts` in its
## `services`.
class_name WgVoltorbFlipScreen
extends WgScreen

## The game's steps, as the reference numbers them.
enum Step {
	WELCOME = 0,
	INVITE = 1,
	HIDE = 2,
	DEAL = 3,
	INFO = 10,
	PLAY = 100,
	QUIT_ASK = 110,
	QUIT_REVEAL = 111,
	QUIT_LEVEL = 112,
	WON_SAY = 200,
	WON_PAY = 201,
	WON_RESET = 202,
	WON_REVEAL = 203,
	WON_LEVEL = 204,
	LOST = 300,
	LOST_WAIT = 301,
	LOST_SOUND = 302,
	LOST_REVEAL = 303,
	LOST_PAUSE = 304,
	LOST_SAY = 305,
	SUSPENSE = 400,
	SUSPENSE_WAIT = 401,
	SUSPENSE_SOUND = 402,
	SUSPENSE_PAUSE = 403,
	SUSPENSE_REVEAL = 404,
	LEAVE = 999,
}
## A card's turn: none, face up, face down.
enum Turn { NONE, UP, DOWN }
## What plays over a card turned up: nothing, its points, a Voltorb's blast.
enum Effect { NONE, POINTS, BLAST }

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

## The reference's frame, at 60 a second.
const TICK := 1.0 / 60.0
const TIME_SLACK := 0.000001
const SIDE := WgVoltorbFlipBoard.SIDE
## The cursor's column of the memo, and its row of the quit button.
const MEMO_COLUMN := 5
const QUIT_ROW := 5
## The memo's marks; its fifth row leaves it.
const MARKS := 4
## A card turns in 16 frames, its face changing at the 8th.
const TURN_FRAMES := 16
const TURN_FACE := 8
## The cursor moves in 9 frames.
const CURSOR_FRAMES := 8
## The coins roll in 20 frames.
const ROLL_FRAMES := 20
## The points' effect lasts 24 frames, its drawing changing every 6; the
## blast 42, the music fading at its 1st, its sound at its 12th.
const POINTS_FRAMES := 24
const BLAST_FRAMES := 42
const BLAST_FADE := 1
const BLAST_SOUND := 12
const EFFECT_DRAWING := 6
## Lost: 40 frames before the sound, 120 once the cards are turned.
const LOST_WAIT_FRAMES := 40
const LOST_PAUSE_FRAMES := 120
## A card whose column and row hide this many Voltorbs comes after a
## suspense: the music fading in 0.5 s, 20 frames, its sound, 200 frames.
const SUSPENSE_VOLTORBS := 5
const SUSPENSE_WAIT_FRAMES := 20
const SUSPENSE_PAUSE_FRAMES := 200
const MUSIC_FADE := 0.5
## Godot's theme: the board's corner, a cell's step and a card's size.
const BOARD_CORNER := Vector2(6, 42)
const CELL_STEP := 32
const CARD_SIZE := Vector2(28, 28)

## The board's rules, as the reference's (see `WgVoltorbFlipBoard`); the
## highest level.
@export var voltorbs := 5
@export var voltorbs_per_level := 2
@export var points := 24
@export var most_in_line := 4
@export var three_chances: Array[int] = [0, 50, 60, 60, 70, 70]
@export var highest_level := 5

@export_group("Texts")
@export var title_text := "wg.voltorb.title"
@export var welcome_text := "wg.voltorb.welcome"
@export var invite_text := "wg.voltorb.invite"
@export var play_text := "wg.voltorb.play"
@export var info_text := "wg.voltorb.info"
@export var leave_text := "wg.voltorb.leave"
@export var info_question_text := "wg.voltorb.info_question"
@export var rules_text := "wg.voltorb.rules"
@export var clues_text := "wg.voltorb.clues"
@export var memo_text := "wg.voltorb.memo"
@export var back_text := "wg.voltorb.back"
@export var rules_said_text := "wg.voltorb.rules_said"
@export var clues_said_text := "wg.voltorb.clues_said"
@export var memo_said_text := "wg.voltorb.memo_said"
@export var quit_question_text := "wg.voltorb.quit_question"
@export var yes_text := "wg.voltorb.yes"
@export var no_text := "wg.voltorb.no"
@export var pocketed_text := "wg.voltorb.pocketed"
@export var level_down_text := "wg.voltorb.level_down"
@export var won_text := "wg.voltorb.won"
@export var all_found_text := "wg.voltorb.all_found"
@export var won_coins_text := "wg.voltorb.won_coins"
@export var level_up_text := "wg.voltorb.level_up"
@export var lost_text := "wg.voltorb.lost"
@export var level_label_text := "wg.voltorb.level_label"

@export_group("Sounds")
## The named sounds (`audio` config) of a card's points, a Voltorb's blast,
## the round lost, the suspense and the round won.
@export var points_sound := &"voltorb_points"
@export var blast_sound := &"voltorb_blast"
@export var lost_sound := &"voltorb_lost"
@export var suspense_sound := &"voltorb_suspense"
@export var won_sound := &"voltorb_won"

## The story value holding the player's coins.
var coins_value := &"coins"
var step := Step.WELCOME
## The level, from 1: it starts at 1 each time the game opens.
var level := 1
var board: WgVoltorbFlipBoard
## Each card face up or not; turning (`Turn`) and the frames it has turned.
var faces: Array[bool] = []
var turning: Array[Turn] = []
var turned := PackedInt32Array()
## Each card's memo marks, bit `i` the memo's `i`th.
var marks := PackedInt32Array()
## The memo's mark chosen, -1 for none: confirm on a card face down then
## marks it.
var memo := -1
## The cursor's cell (column 5: the memo, row 5: the quit button), where it
## comes from, and the frames it has moved (-1: still).
var cursor := Vector2i.ZERO
var cursor_from := Vector2i.ZERO
var cursor_moved := -1
## The black veil over the board while asking to play.
var veiled := true
## The coins and the round's coins as shown, and the level shown.
var coins_shown := 0
var gain_shown := 0
var level_shown := 1
## The effect playing over card `effect_place`, its frames and drawing.
var effect := Effect.NONE
var effect_place := -1
var effect_frames := 0
var effect_drawing := 0

var _random: RandomNumberGenerator
## The coins and the round's coins, and how they roll: from, to, frames.
var _coins := 0.0
var _gain := 0.0
var _coins_roll := Vector3.ZERO
var _gain_roll := Vector3.ZERO
var _coins_rolled := -1
var _gain_rolled := -1
## The cards worth points the player turned this round.
var _flipped := 0
var _counter := 0
var _last_level := 1
var _no_effect := false
var _frames := 0.0
var _talking := false
var _held: Array[String] = []
var _pressed: Array[String] = []


func _on_open(args: Dictionary) -> void:
	coins_value = StringName(str(args.get("coins", "coins")))
	_random = args.get("random") as RandomNumberGenerator
	if _random == null:
		_random = RandomNumberGenerator.new()
	_coins = float(_story_coins())
	coins_shown = int(_coins)
	board = _drawn(1)
	faces.resize(SIDE * SIDE)
	faces.fill(false)
	turning.resize(SIDE * SIDE)
	turning.fill(Turn.NONE)
	turned.resize(SIDE * SIDE)
	marks.resize(SIDE * SIDE)
	_show()
	_wire_pointer()


func _process(delta: float) -> void:
	advance(delta)


## Runs the screen `delta` seconds on, a frame at a time; nothing runs while
## a message is said.
func advance(delta: float) -> void:
	if _talking:
		return
	_frames += delta
	while _frames >= TICK - TIME_SLACK and not is_closed() and not _talking:
		_frames -= TICK
		_frame()


## The round's coins.
func gain() -> int:
	return int(_gain)


## The cards worth points the player turned this round.
func flipped() -> int:
	return _flipped


## Whether the memo is on: confirm on a card face down marks it.
func is_marking() -> bool:
	return memo >= 0


func _on_input(event: InputEvent) -> bool:
	take_quietly()
	for key: String in ["left", "right", "up", "down"]:
		var action: String = services.dialogue.config().actions[key]
		if not InputMap.has_action(action) or not event.is_action(action):
			continue
		if event.is_pressed():
			if key not in _held:
				_held.append(key)
		elif not event.is_pressed():
			_held.erase(key)
	for key: String in ["confirm", "cancel"]:
		if services.dialogue.is_action(event, key):
			_pressed.append(key)
	return true


## The pointer's right button is cancel; its wheel is no key here.
func _takes_pointer_keys() -> bool:
	return true


func _pointer_key(key: String) -> String:
	return key if key == "cancel" else ""


## The pointer over `cell` (feature 44): a card, a memo row or the quit
## button (`MEMO_COLUMN`, `QUIT_ROW`), the cursor there at once, while a
## round is played.
func point_at(cell: Vector2i) -> void:
	if step == Step.PLAY:
		cursor = cell
		cursor_moved = -1


## A click on `cell`: the cursor there, then what confirm does there, read
## with the keys: lost while the board holds the frame, as the reference's.
func click_on(cell: Vector2i) -> void:
	if step == Step.PLAY:
		point_at(cell)
		_pressed.append("confirm")


## The keys are read each frame: none goes again.
func _repeats(_key: String) -> bool:
	return false


func _frame() -> void:
	if _turn_cards():
		_frame_done()
		return
	if _move_cursor():
		_frame_done()
		return
	if _roll_coins():
		_frame_done()
		return
	if await _step():
		_frame_done()
		return
	_no_effect = false
	_read_direction()
	_read_keys()
	_frame_done()


func _frame_done() -> void:
	_pressed.clear()
	_show()


## The cards turning, then the effect over the one turned last: true while
## one of them holds the frame.
func _turn_cards() -> bool:
	var holding := false
	var done := -1
	for place in SIDE * SIDE:
		var state := _turn_card(place)
		if state == 1:
			holding = true
		elif state == 2 and not holding and done < 0:
			done = place
	if holding:
		return true
	if done >= 0:
		if not _no_effect:
			_start_effect(done)
		return false
	if _no_effect or effect == Effect.NONE:
		return false
	_play_effect()
	return true


## Card `place` turned one frame on: 0 not turning, 1 turning, 2 done this
## frame.
func _turn_card(place: int) -> int:
	if turning[place] == Turn.NONE:
		return 0
	if turned[place] == TURN_FACE:
		faces[place] = turning[place] == Turn.UP
	if turned[place] == TURN_FRAMES:
		turning[place] = Turn.NONE
		turned[place] = 0
		return 2
	turned[place] += 1
	return 1


func _start_effect(place: int) -> void:
	effect = Effect.BLAST if board.cards[place] == WgVoltorbFlipBoard.VOLTORB else Effect.POINTS
	effect_place = place
	effect_frames = 0
	effect_drawing = 0


func _play_effect() -> void:
	if effect == Effect.POINTS:
		if effect_frames == 0:
			_sound(points_sound)
		if effect_frames == POINTS_FRAMES:
			effect = Effect.NONE
	else:
		if effect_frames == BLAST_FADE:
			_memorize_music()
			_fade_music()
		if effect_frames == BLAST_SOUND:
			_sound(blast_sound)
		if effect_frames == BLAST_FRAMES:
			effect = Effect.NONE
	if effect != Effect.NONE and effect_frames > 0 and effect_frames % EFFECT_DRAWING == 0:
		@warning_ignore("integer_division")
		effect_drawing = effect_frames / EFFECT_DRAWING
	effect_frames += 1


func _move_cursor() -> bool:
	if cursor_moved < 0:
		return false
	cursor_moved += 1
	if cursor_moved > CURSOR_FRAMES:
		cursor_moved = -1
	return true


## The numbers shown, then the coins rolling: true while they roll.
func _roll_coins() -> bool:
	coins_shown = int(_coins)
	gain_shown = int(_gain)
	level_shown = level
	if _coins_rolled < 0 and _gain_rolled < 0:
		return false
	if _coins_rolled >= 0:
		_coins_rolled += 1
		_coins = _rolled(_coins_roll, _coins_rolled)
		if _coins_rolled >= ROLL_FRAMES:
			_coins_rolled = -1
	if _gain_rolled >= 0:
		_gain_rolled += 1
		_gain = _rolled(_gain_roll, _gain_rolled)
		if _gain_rolled >= ROLL_FRAMES:
			_gain_rolled = -1
	_set_story_coins(int(_coins))
	return true


## The value rolling from `roll.x` to `roll.y`, `frames` of `ROLL_FRAMES`
## on: on `roll.y` at the last one.
## Why: Better than the reference: its steps added up went past the value
## (0 to 24 gave 25).
static func _rolled(roll: Vector3, frames: int) -> float:
	return roll.x + (roll.y - roll.x) * frames / ROLL_FRAMES


func _roll_coins_to(target: float) -> void:
	if target != _coins:
		_coins_roll = Vector3(_coins, target, 0)
		_coins_rolled = 0


func _roll_gain_to(target: float) -> void:
	if target != _gain:
		_gain_roll = Vector3(_gain, target, 0)
		_gain_rolled = 0


## The game's step: true when it holds the frame (the keys not read).
func _step() -> bool:
	if step == Step.LEAVE:
		close()
		return true
	if step < Step.PLAY:
		await _step_menu()
		return true
	if step < Step.WON_SAY:
		return await _step_play()
	if step < Step.LOST:
		await _step_won()
		return true
	if step < Step.SUSPENSE:
		await _step_lost()
		return true
	_step_suspense()
	return true


func _step_menu() -> void:
	match step:
		Step.WELCOME:
			veiled = true
			await _say(welcome_text)
			step = Step.INVITE
		Step.INVITE:
			veiled = true
			var chosen := await _ask(
				invite_text, [play_text, info_text, leave_text], {"level": level}
			)
			step = [Step.HIDE, Step.INFO, Step.LEAVE][chosen]
		Step.HIDE:
			_no_effect = true
			for place in SIDE * SIDE:
				_turn_down(place)
			step = Step.DEAL
		Step.DEAL:
			board = _drawn(level)
			veiled = false
			step = Step.PLAY
		Step.INFO:
			var chosen := await _ask(
				info_question_text, [rules_text, clues_text, memo_text, back_text]
			)
			if chosen < 3:
				await _say([rules_said_text, clues_said_text, memo_said_text][chosen])
			else:
				step = Step.INVITE


func _step_play() -> bool:
	match step:
		Step.PLAY:
			if board.product() == board.product(faces):
				step = Step.WON_SAY
				return true
		Step.QUIT_ASK:
			var chosen := await _ask(quit_question_text, [yes_text, no_text], {"coins": gain()})
			if chosen == 0:
				await _say(pocketed_text, {"coins": gain()})
				_roll_coins_to(_coins + gain())
				step = Step.QUIT_REVEAL
			else:
				step = Step.PLAY
		Step.QUIT_REVEAL:
			_reveal_all()
			step = Step.QUIT_LEVEL
			return true
		Step.QUIT_LEVEL:
			_last_level = level
			_drop_level()
			if _last_level > level:
				await _say(level_down_text, {"level": level})
			_gain = 0.0
			step = Step.INVITE
	return false


func _step_won() -> void:
	match step:
		Step.WON_SAY:
			_sound(won_sound)
			await _say(won_text)
			await _say(all_found_text)
			await _say(won_coins_text, {"coins": gain()})
			step = Step.WON_PAY
		Step.WON_PAY:
			_roll_coins_to(_coins + gain())
			step = Step.WON_RESET
		Step.WON_RESET:
			_roll_gain_to(0.0)
			step = Step.WON_REVEAL
		Step.WON_REVEAL:
			_reveal_all()
			step = Step.WON_LEVEL
		Step.WON_LEVEL:
			_last_level = level
			level = mini(level + 1, highest_level)
			if _last_level < level:
				await _say(level_up_text, {"level": level})
			step = Step.INVITE


func _step_lost() -> void:
	match step:
		Step.LOST:
			_counter = 0
			step = Step.LOST_WAIT
		Step.LOST_WAIT:
			_counter += 1
			if _counter >= LOST_WAIT_FRAMES:
				step = Step.LOST_SOUND
		Step.LOST_SOUND:
			_sound(lost_sound)
			_roll_gain_to(0.0)
			step = Step.LOST_REVEAL
		Step.LOST_REVEAL:
			_last_level = level
			_drop_level()
			_reveal_all()
			_counter = 0
			step = Step.LOST_PAUSE
		Step.LOST_PAUSE:
			_counter += 1
			if _counter >= LOST_PAUSE_FRAMES:
				step = Step.LOST_SAY
		Step.LOST_SAY:
			await _say(lost_text)
			if _last_level > level:
				await _say(level_down_text, {"level": level})
			_restore_music()
			step = Step.INVITE


func _step_suspense() -> void:
	match step:
		Step.SUSPENSE:
			_memorize_music()
			_fade_music()
			_counter = 0
			step = Step.SUSPENSE_WAIT
		Step.SUSPENSE_WAIT:
			_counter += 1
			if _counter >= SUSPENSE_WAIT_FRAMES:
				step = Step.SUSPENSE_SOUND
		Step.SUSPENSE_SOUND:
			_sound(suspense_sound)
			_counter = 0
			step = Step.SUSPENSE_PAUSE
		Step.SUSPENSE_PAUSE:
			_counter += 1
			if _counter >= SUSPENSE_PAUSE_FRAMES:
				step = Step.SUSPENSE_REVEAL
		Step.SUSPENSE_REVEAL:
			if _reveal(WgVoltorbFlipBoard.place_of(cursor.x, cursor.y)):
				step = Step.PLAY
			_restore_music()


## The level as the main games set it once a round ends without being won:
## down to the cards worth points the player turned, if fewer, never under
## 1. Why: Better than the reference: it counted the Voltorb turned too, and
## put the level back to 1 on leaving a round.
func _drop_level() -> void:
	level = clampi(_flipped, 1, level)


func _read_direction() -> void:
	for key: String in ["right", "left", "down", "up"]:
		if key in _held:
			_move_on_board(
				{"right": Vector2i.RIGHT, "left": Vector2i.LEFT, "down": Vector2i.DOWN}.get(
					key, Vector2i.UP
				)
			)
			return


func _move_on_board(by: Vector2i) -> void:
	cursor_from = cursor
	if cursor.y == QUIT_ROW and by.x != 0:
		cursor = Vector2i(SIDE - 1 if by.x < 0 else MEMO_COLUMN, SIDE - 1)
	else:
		cursor += by
	cursor = cursor.clamp(Vector2i.ZERO, Vector2i(MEMO_COLUMN, QUIT_ROW))
	cursor_moved = 0


func _read_keys() -> void:
	if "confirm" in _pressed:
		if cursor.x == MEMO_COLUMN and cursor.y < QUIT_ROW:
			_choose_memo(cursor.y)
		elif cursor.y == QUIT_ROW:
			step = Step.QUIT_ASK
		else:
			_confirm_card(WgVoltorbFlipBoard.place_of(cursor.x, cursor.y))
	if "cancel" in _pressed:
		step = Step.QUIT_ASK


## The memo's row `row` chosen: its mark, or none for the fifth.
func _choose_memo(row: int) -> void:
	memo = row if row < MARKS else -1


func _confirm_card(place: int) -> void:
	if faces[place]:
		return
	if is_marking():
		marks[place] ^= 1 << memo
		return
	@warning_ignore("integer_division")
	var column := place / SIDE
	var row := place % SIDE
	if board.voltorbs_in_column(column) + board.voltorbs_in_row(row) >= SUSPENSE_VOLTORBS:
		step = Step.SUSPENSE
	else:
		_reveal(place)


## Turns card `place` up: its points multiply the round's coins (true); a
## Voltorb loses the round (false).
func _reveal(place: int) -> bool:
	_turn_up(place)
	if board.cards[place] == WgVoltorbFlipBoard.VOLTORB:
		step = Step.LOST
		return false
	_flipped += 1
	if _gain == 0.0:
		_gain = 1.0
	var from := _gain
	_roll_gain_to(from * board.cards[place])
	return true


func _reveal_all() -> void:
	_no_effect = true
	for place in SIDE * SIDE:
		_turn_up(place)


## Card `place` turning up, unless face up, as the reference's: its marks
## off.
func _turn_up(place: int) -> void:
	if faces[place]:
		return
	turning[place] = Turn.UP
	turned[place] = 0
	marks[place] = 0


## Card `place` turning down, unless face down: its marks off.
func _turn_down(place: int) -> void:
	if not faces[place]:
		return
	turning[place] = Turn.DOWN
	turned[place] = 0
	marks[place] = 0


func _drawn(at_level: int) -> WgVoltorbFlipBoard:
	_flipped = 0
	return WgVoltorbFlipBoard.drawn(
		at_level, _random, voltorbs, voltorbs_per_level, points, most_in_line, three_chances
	)


func _say(text: String, values := {}) -> void:
	_talking = true
	await services.dialogue.say(text, {"values": values})
	_talked()


## Asks `text`, the screen shown as it stands first (the veil over the
## board as it asks to play).
func _ask(text: String, choices: Array, values := {}) -> int:
	_talking = true
	_show()
	var chosen := await services.dialogue.ask(text, choices, {"values": values})
	_talked()
	return chosen


## A message said: the directions are held as they stand, as the reference
## reads them each frame; the message took their presses and releases.
func _talked() -> void:
	_talking = false
	for key: String in ["left", "right", "up", "down"]:
		var action: String = services.dialogue.config().actions[key]
		if not InputMap.has_action(action) or not Input.is_action_pressed(action):
			_held.erase(key)
		elif key not in _held:
			_held.append(key)


func _story_coins() -> int:
	return int(services.story.value(coins_value)) if services.story != null else 0


func _set_story_coins(count: int) -> void:
	if services.story != null:
		services.story.set_value(coins_value, count)


func _sound(role: StringName) -> void:
	if services.audio != null and not role.is_empty():
		services.audio.play(role)


func _memorize_music() -> void:
	if services.audio != null:
		services.audio.memorize()


func _fade_music() -> void:
	if services.audio != null:
		services.audio.fade_music(MUSIC_FADE)


func _restore_music() -> void:
	if services.audio != null:
		services.audio.restore()


## The pointer's parts (`Pointer`, each named `<column>_<row>`) over the
## look's, on top: the cards, the memo's rows and the quit button.
func _wire_pointer() -> void:
	var parts := Control.new()
	parts.name = "Pointer"
	parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(parts)
	var cells: Array[Vector2i] = [Vector2i(MEMO_COLUMN, QUIT_ROW)]
	for column in MEMO_COLUMN + 1:
		for row in SIDE:
			cells.append(Vector2i(column, row))
	for cell in cells:
		var box := _cell_rect(cell)
		var made := Control.new()
		made.name = "%d_%d" % [cell.x, cell.y]
		made.position = box.position
		made.size = box.size
		parts.add_child(made)
		_Pointer.listen(made, point_at.bind(cell), click_on.bind(cell))


## Overridden by a look: where the pointer finds `cell`. Godot's theme:
## where the cursor frames it.
func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(BOARD_CORNER + Vector2(cell) * CELL_STEP, CARD_SIZE)


## Overridden by a look: shows the board, the cursor, the numbers, the
## effect and the veil as they stand.
func _show() -> void:
	queue_redraw()


## Godot's theme: the cards as numbers or `V` face up, `?` face down; the
## cursor's frame; the columns' and rows' points and Voltorbs; the coins.
func _draw() -> void:
	if board == null:
		return
	var font := get_theme_default_font()
	for place in SIDE * SIDE:
		@warning_ignore("integer_division")
		var corner := _cell_rect(Vector2i(place / SIDE, place % SIDE)).position
		draw_rect(Rect2(corner, CARD_SIZE), Color(0.2, 0.5, 0.3))
		var card := board.cards[place]
		var written := ("V" if card == 0 else str(card)) if faces[place] else "?"
		draw_string(font, corner + Vector2(10, 20), written)
	for line in SIDE:
		var below := Vector2(6 + 32 * line, 42 + 32 * SIDE + 12)
		draw_string(
			font, below, "%d/%d" % [board.points_in_column(line), board.voltorbs_in_column(line)]
		)
		var beside := Vector2(6 + 32 * SIDE + 2, 42 + 32 * line + 18)
		draw_string(
			font, beside, "%d/%d" % [board.points_in_row(line), board.voltorbs_in_row(line)]
		)
	draw_rect(_cell_rect(cursor), Color.YELLOW if memo < 0 else Color.CYAN, false)
	draw_string(font, Vector2(227, 190), "%07d" % coins_shown)
	draw_string(font, Vector2(248, 220), "%05d" % gain_shown)
	if veiled:
		draw_rect(Rect2(Vector2.ZERO, Vector2(320, 240)), Color(0, 0, 0, 0.5))
