## A slot machine's screen, in Godot's theme, as the reference's: three
## reels of seven symbols each, shuffled once as it opens. Up and down set
## the bet, 1 to 3 coins; confirm pays it and spins the reels; left, up and
## right stop the first, second and third. The rows the bet plays pay their
## best: the middle row for 1 coin, the three rows for 2, the diagonals too
## for 3. The coins and the bet roll to their new values, 3 a frame. Cancel,
## the quit button or the pointer's right button leaves while no reel
## spins; no coin left, it closes.
##
## A game's scene extends it (`_show_*()`) and points
## `wildgrass/screens/slot_machine` to it. Opened with `coins`, the story
## value holding the player's coins (`coins` by default), `speed`, the
## reels' pixels a frame (2), and `random`, a `RandomNumberGenerator` to
## shuffle the reels with (a new one, seeded at random, by default); it
## reads the engine's `story`, `audio` and `dialogue` in its `services`.
class_name WgSlotMachineScreen
extends WgScreen

## Paying a bet, or the reels spinning until the coins are counted.
enum Stage { BETTING, SPINNING }

## The reels, the rows seen, and each reel's symbols.
const REELS := 3
const ROWS := 3
const SYMBOLS := 7
## A symbol's height on a reel, in pixels: the reels turn by it.
const CELL := 22
## The reference's frame, at 60 a second.
const TICK := 1.0 / 60.0
## The coins and the bet shown roll this much a frame.
const ROLL := 3
## Time sums meeting a frame's end within this are at it.
const TIME_SLACK := 0.000001

## A full row of a symbol pays this (symbols from 0, the reference's `v1`
## to `v7`); a full row of `replay_symbol` spins again for free; a full
## row of another pays nothing.
@export var full_pays: Dictionary[int, int] = {1: 3, 2: 300, 3: 12, 4: 6, 6: 300}
@export var replay_symbol := 0
## Without a paying full row, a row pays its best: one `cherry` and two,
## or two of one of `sevens` with the other.
@export var cherry := 5
@export var one_cherry_pays := 2
@export var two_cherries_pay := 4
@export var sevens: Array[int] = [2, 6]
@export var mixed_sevens_pay := 90
## The most coins bet.
@export var most_bet := 3

@export_group("Texts")
## The quit button's words.
@export var quit_text := "wg.slot_machine.quit"

@export_group("Sounds")
## The named sounds (`audio` config) of a bet changed or a reel stopped,
## a bet paid, a bet the coins cannot pay, and leaving.
@export var cursor_sound := &"cursor"
@export var pay_sound := &"confirm"
@export var buzzer_sound := &"buzzer"
@export var leave_sound := &"cancel"

## The story value holding the player's coins.
var coins_value := &"coins"
## The reels' pixels a frame.
var speed := 2
var stage := Stage.BETTING
## The coins bet.
var bet := 1
## Each reel's symbols, top to bottom; each reel's turn in pixels, from 0
## to `SYMBOLS * CELL`; each reel stopped or not.
var reels: Array[PackedInt32Array] = []
var turns := PackedInt32Array()
var stopped: Array[bool] = []
## The coins and the number beside them as shown, and as they roll to.
var coins_shown := 0
var coins_target := 0
var number_shown := 1
var number_target := 1

var _frames := 0.0
var _quit_button: Button


func _on_open(args: Dictionary) -> void:
	coins_value = StringName(str(args.get("coins", "coins")))
	speed = int(args.get("speed", 2))
	var random := args.get("random") as RandomNumberGenerator
	if random == null:
		random = RandomNumberGenerator.new()
	for reel in REELS:
		var symbols := PackedInt32Array(range(SYMBOLS))
		for at in range(SYMBOLS - 1, 0, -1):
			var other := random.randi_range(0, at)
			var kept := symbols[at]
			symbols[at] = symbols[other]
			symbols[other] = kept
		reels.append(symbols)
		turns.append(0)
		stopped.append(true)
	coins_shown = coins()
	coins_target = coins_shown
	_show_reels()
	_show_numbers()
	_build_quit()


func _process(delta: float) -> void:
	advance(delta)


## Runs the screen `delta` seconds on, a frame at a time.
func advance(delta: float) -> void:
	_frames += delta
	while _frames >= TICK - TIME_SLACK and not is_closed():
		_frames -= TICK
		_frame()


## The player's coins.
func coins() -> int:
	return int(services.story.value(coins_value)) if services.story != null else 0


## Symbol `row` (0 the top one) of reel `reel` as it stands.
func symbol(reel: int, row := 1) -> int:
	@warning_ignore("integer_division")
	return reels[reel][(turns[reel] / CELL + row) % SYMBOLS]


## Whether reel `reel` is stopped on a symbol.
func is_still(reel: int) -> bool:
	return stopped[reel] and turns[reel] % CELL == 0


## The rows bet `bet` plays, each its three symbols.
func rows() -> Array[PackedInt32Array]:
	var played: Array[PackedInt32Array] = []
	if bet == 1:
		played.append(_row(func(_reel: int) -> int: return 1))
		return played
	for row in ROWS:
		played.append(_row(func(_reel: int) -> int: return row))
	if bet >= 3:
		played.append(_row(func(reel: int) -> int: return reel))
		played.append(_row(func(reel: int) -> int: return ROWS - 1 - reel))
	return played


## What the rows played pay, as the reference's: the best full row; none,
## a free spin (-1) for a full row of `replay_symbol`; none, the best row of
## cherries or mixed sevens; else 0.
func payout() -> int:
	var best := -1
	var replay := false
	for row in rows():
		if row[0] == row[1] and row[1] == row[2]:
			if full_pays.has(row[0]):
				best = maxi(best, full_pays[row[0]])
			elif row[0] == replay_symbol:
				replay = true
	if best >= 0:
		return best
	if replay:
		return -1
	best = 0
	for row in rows():
		var cherries := row.count(cherry)
		if cherries == 1:
			best = maxi(best, one_cherry_pays)
		elif cherries == 2:
			best = maxi(best, two_cherries_pay)
		elif row.count(sevens[0]) + row.count(sevens[1]) == 3 and row.count(sevens[0]) in [1, 2]:
			best = maxi(best, mixed_sevens_pay)
	return best


func _on_input(event: InputEvent) -> bool:
	take_quietly()
	var dialogue := services.dialogue
	if stage == Stage.BETTING:
		if dialogue.is_action(event, "confirm"):
			_pay()
		elif dialogue.is_action(event, "cancel"):
			_leave()
		elif dialogue.is_action(event, "down"):
			_set_bet(bet - 1)
		elif dialogue.is_action(event, "up"):
			_set_bet(bet + 1)
	elif dialogue.is_action(event, "left"):
		_stop(0)
	elif dialogue.is_action(event, "up"):
		_stop(1)
	elif dialogue.is_action(event, "right"):
		_stop(2)
	return true


## Up and down go again while held, setting the bet; nothing else does.
func _repeats(key: String) -> bool:
	return stage == Stage.BETTING and (key == "up" or key == "down")


## The pointer's right button is cancel, leaving while a bet may be paid
## (feature 44); its wheel is no key here.
func _takes_pointer_keys() -> bool:
	return true


func _pointer_key(key: String) -> String:
	return key if key == "cancel" else ""


## The quit button clicked: leaves while a bet may be paid.
func click_quit() -> void:
	if stage == Stage.BETTING and not is_closed():
		_leave()


func _frame() -> void:
	if stage == Stage.BETTING and coins() <= 0:
		close()
		return
	if stage == Stage.SPINNING and stopped.all(func(still: bool) -> bool: return still):
		if _is_done():
			stage = Stage.BETTING
	for reel in REELS:
		_turn(reel)
	coins_shown = _rolled(coins_shown, coins_target)
	number_shown = _rolled(number_shown, number_target)
	_show_reels()
	_show_numbers()


func _turn(reel: int) -> void:
	if is_still(reel):
		return
	if stopped[reel]:
		for each in speed:
			turns[reel] -= 1
			if posmod(turns[reel], CELL) == 0:
				break
	else:
		turns[reel] -= speed
	turns[reel] = posmod(turns[reel], SYMBOLS * CELL)


static func _rolled(shown: int, target: int) -> int:
	if target > shown:
		return mini(shown + ROLL, target)
	return maxi(shown - ROLL, target)


func _is_done() -> bool:
	for reel in REELS:
		if not is_still(reel):
			return false
	return coins_shown == coins_target and number_shown == number_target


func _pay() -> void:
	if coins() < bet:
		_sound(buzzer_sound)
		return
	_sound(pay_sound)
	_set_coins(coins() - bet)
	coins_target = coins()
	for reel in REELS:
		stopped[reel] = false
	stage = Stage.SPINNING


func _leave() -> void:
	_sound(leave_sound)
	close()


func _set_bet(wanted: int) -> void:
	bet = posmod(wanted - 1, most_bet) + 1
	_sound(cursor_sound)
	number_shown = bet
	number_target = bet
	_show_numbers()


func _stop(reel: int) -> void:
	if stopped[reel]:
		return
	_sound(cursor_sound)
	stopped[reel] = true
	if not stopped.all(func(still: bool) -> bool: return still):
		return
	var won := payout()
	if won < 0:
		for each in REELS:
			stopped[each] = false
		return
	number_shown = won
	number_target = bet
	_set_coins(coins() + won)
	coins_target = coins()
	_show_numbers()


func _set_coins(count: int) -> void:
	if services.story != null:
		services.story.set_value(coins_value, count)


func _row(row_of: Callable) -> PackedInt32Array:
	var row := PackedInt32Array()
	for reel in REELS:
		row.append(symbol(reel, row_of.call(reel)))
	return row


func _sound(role: StringName) -> void:
	if services.audio != null and not role.is_empty():
		services.audio.play(role)


## Overridden by a look: builds its own quit button, its click calling
## `click_quit()`. Godot's theme: a button under the numbers.
func _build_quit() -> void:
	_quit_button = Button.new()
	_quit_button.name = "Quit"
	_quit_button.text = quit_text
	_quit_button.focus_mode = Control.FOCUS_NONE
	_quit_button.position = Vector2(216, 196)
	_quit_button.pressed.connect(click_quit)
	add_child(_quit_button)


## Overridden by a look: shows the reels as `turns` stand.
func _show_reels() -> void:
	queue_redraw()


## Overridden by a look: shows `coins_shown` and `number_shown`.
func _show_numbers() -> void:
	queue_redraw()


## Godot's theme: each reel its three symbols seen, numbered 1 to 7, the
## middle row marked; the coins and the bet or the win below.
func _draw() -> void:
	var font := get_theme_default_font()
	for reel in REELS:
		var corner := Vector2(104 + 40 * reel, 64)
		draw_rect(Rect2(corner, Vector2(28, CELL * ROWS)), Color(0.15, 0.15, 0.2))
		var offset := float(turns[reel] % CELL)
		for row in ROWS:
			var at := corner + Vector2(10, CELL * row + CELL - 6 - offset)
			draw_string(font, at, str(symbol(reel, row) + 1))
	draw_rect(Rect2(100, 64 + CELL, 116, CELL), Color.YELLOW, false)
	draw_string(font, Vector2(114, 200), "%07d" % coins_shown)
	draw_string(font, Vector2(174, 200), "%03d" % number_shown)
