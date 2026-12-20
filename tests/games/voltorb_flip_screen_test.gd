extends GdUnitTestSuite

# Voltorb Flip's screen in Godot's theme, as the reference's: asked to play,
# a board dealt; the cursor, cards turned up, their points multiplying the
# round's coins; a Voltorb, the suspense, a round won or left; the memo;
# each wait counted in frames as the reference's.

const World := preload("res://tests/support/bag_screen_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const TICK := 1.0 / 60.0
const STEP := WgVoltorbFlipScreen.Step

## A board: column 0 a Voltorb then 2, 3, 1, 1; the other columns worth 1
## but for a Voltorb at the top of columns 1 and 2.
const LAID: Array[int] = [
	0,
	2,
	3,
	1,
	1,
	0,
	1,
	1,
	1,
	1,
	0,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
	1,
]


class Sounds:
	extends WgAudioService
	var played: Array[String] = []

	func play(role: StringName) -> void:
		played.append(str(role))

	func memorize() -> void:
		played.append("memorize")

	func fade_music(seconds: float) -> void:
		played.append("fade %s" % seconds)

	func restore() -> void:
		played.append("restore")


var _world: World
var _sounds: Sounds


func before_test() -> void:
	_world = World.new(self)
	_sounds = Sounds.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _sounds


func after_test() -> void:
	Input.action_release("ui_right")
	_world.root.free()
	_world.cleanup()


func _open(coins := 100, seed_value := 1) -> WgVoltorbFlipScreen:
	_world.story.set_value(&"coins", coins)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var screen := _world.screens.open(&"voltorb_flip", {"random": random}) as WgVoltorbFlipScreen
	screen.set_process(false)
	return screen


static func _frames(screen: WgVoltorbFlipScreen, count: int) -> void:
	for each in count:
		screen.advance(TICK)


func _release(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = false
	_world.screens.handle_input(event)


## The message said, read; its box goes a frame later.
func _read() -> String:
	_world.write()
	var said := _world.box_text()
	_world.press("ui_accept")
	await get_tree().process_frame
	return said


## The message `screen` says, read to its last page: its first page.
func _read_pages(screen: WgVoltorbFlipScreen) -> String:
	var said := await _read()
	while screen._talking:
		await _read()
	return said


## The question asked, answered with choice `answer`.
func _answer(answer: int) -> String:
	_world.write()
	var said := _world.box_text()
	_world.pick(answer)
	await get_tree().process_frame
	return said


## A game open, its round on `laid` (LAID by default) at play.
func _playing(coins := 100, laid := LAID) -> WgVoltorbFlipScreen:
	var screen := _open(coins)
	_frames(screen, 1)
	await _read()
	_frames(screen, 1)
	await _answer(0)
	_frames(screen, 2)
	screen.board = WgVoltorbFlipBoard.of(laid)
	return screen


## Moves the cursor to `cell`, a step at a time, each step's 9 frames.
func _go(screen: WgVoltorbFlipScreen, cell: Vector2i) -> void:
	while screen.cursor != cell:
		var by := cell - screen.cursor
		var action := (
			"ui_right"
			if by.x > 0
			else "ui_left" if by.x < 0 else "ui_down" if by.y > 0 else "ui_up"
		)
		_world.press(action)
		_frames(screen, 1)
		_release(action)
		_frames(screen, 9)


## Turns the card under the cursor up and lets its turn and effect play.
func _turn(screen: WgVoltorbFlipScreen) -> void:
	_world.press("ui_accept")
	_frames(screen, 1)
	_frames(screen, 17 + 25 + 20)


func test_it_opens_veiled_welcomes_then_asks_to_play_at_level_1() -> void:
	var screen := _open(42)
	assert_bool(screen.veiled).is_true()
	assert_int(screen.level).is_equal(1)
	assert_int(screen.coins_shown).is_equal(42)
	_frames(screen, 1)
	assert_str(await _read()).is_equal("Welcome to Voltorb Flip!")
	_frames(screen, 1)
	_world.write()
	assert_str(_world.box_text()).is_equal("Play Voltorb Flip at level 1?")
	assert_array(_world.choices()).is_equal(["Play", "Info", "Leave"])
	_world.press("ui_cancel")
	await get_tree().process_frame
	_frames(screen, 1)
	assert_bool(screen.is_closed()).is_true()


func test_info_says_the_rules_clues_and_memo_then_back_asks_to_play() -> void:
	var screen := _open()
	_frames(screen, 1)
	await _read()
	_frames(screen, 1)
	await _answer(1)
	var said: Array[String] = []
	for answer in 3:
		_frames(screen, 1)
		_world.write()
		assert_array(_world.choices()).is_equal(["Rules", "Clues", "The memo", "Back"])
		_world.pick(answer)
		await get_tree().process_frame
		said.append(await _read_pages(screen))
	assert_str(said[0]).starts_with("Turn the cards up")
	assert_str(said[1]).starts_with("Each column and each row")
	assert_str(said[2]).starts_with("Choose one of the memo's marks")
	_frames(screen, 1)
	_world.write()
	_world.press("ui_cancel")
	await get_tree().process_frame
	_frames(screen, 1)
	_world.write()
	assert_str(_world.box_text()).is_equal("Play Voltorb Flip at level 1?")


func test_play_deals_a_board_of_its_level_unveiled_two_frames_later() -> void:
	var screen := _open(100, 7)
	_frames(screen, 1)
	await _read()
	_frames(screen, 1)
	await _answer(0)
	assert_int(screen.step).is_equal(STEP.HIDE)
	_frames(screen, 1)
	assert_bool(screen.veiled).is_true()
	_frames(screen, 1)
	assert_bool(screen.veiled).is_false()
	assert_int(screen.step).is_equal(STEP.PLAY)
	assert_int(Array(screen.board.cards).count(0)).is_equal(7)
	assert_array(screen.faces).not_contains([true])


func test_the_cursor_moves_a_cell_a_step_in_9_frames_held_every_10_silently() -> void:
	var screen := await _playing()
	_sounds.played.clear()
	_world.press("ui_right")
	_frames(screen, 1)
	assert_object(screen.cursor).is_equal(Vector2i(1, 0))
	assert_object(screen.cursor_from).is_equal(Vector2i(0, 0))
	assert_int(screen.cursor_moved).is_equal(0)
	_frames(screen, 9)
	assert_object(screen.cursor).is_equal(Vector2i(1, 0))
	assert_int(screen.cursor_moved).is_equal(-1)
	_frames(screen, 1)
	assert_object(screen.cursor).is_equal(Vector2i(2, 0))
	# Right comes before left, down and up.
	_world.press("ui_down")
	_frames(screen, 10)
	assert_object(screen.cursor).is_equal(Vector2i(3, 0))
	_release("ui_right")
	_frames(screen, 10)
	assert_object(screen.cursor).is_equal(Vector2i(3, 1))
	_release("ui_down")
	_frames(screen, 10)
	assert_object(screen.cursor).is_equal(Vector2i(3, 1))
	assert_array(_sounds.played).is_empty()


func test_the_cursor_reaches_the_memo_and_the_quit_button_and_stops_at_the_edges() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(5, 4))
	_world.press("ui_right")
	_frames(screen, 1)
	_release("ui_right")
	assert_object(screen.cursor).is_equal(Vector2i(5, 4))
	assert_int(screen.cursor_moved).is_equal(0)
	_frames(screen, 9)
	_go(screen, Vector2i(5, 5))
	# From the quit button, left goes to the board's corner, right to the
	# memo's last row.
	_world.press("ui_left")
	_frames(screen, 1)
	_release("ui_left")
	assert_object(screen.cursor).is_equal(Vector2i(4, 4))
	_frames(screen, 9)
	_go(screen, Vector2i(2, 5))
	_world.press("ui_right")
	_frames(screen, 1)
	_release("ui_right")
	assert_object(screen.cursor).is_equal(Vector2i(5, 4))
	_frames(screen, 9)
	_go(screen, Vector2i(0, 0))
	_world.press("ui_up")
	_frames(screen, 1)
	_release("ui_up")
	assert_object(screen.cursor).is_equal(Vector2i(0, 0))


func test_a_card_turns_up_in_16_frames_its_face_at_the_9th() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(1, 1))
	_world.press("ui_accept")
	_frames(screen, 1)
	var place := WgVoltorbFlipBoard.place_of(1, 1)
	assert_int(screen.turning[place]).is_equal(WgVoltorbFlipScreen.Turn.UP)
	assert_bool(screen.faces[place]).is_false()
	_frames(screen, 8)
	assert_bool(screen.faces[place]).is_false()
	_frames(screen, 1)
	assert_bool(screen.faces[place]).is_true()
	_frames(screen, 7)
	assert_int(screen.turning[place]).is_equal(WgVoltorbFlipScreen.Turn.UP)
	assert_int(screen.effect).is_equal(WgVoltorbFlipScreen.Effect.NONE)
	_frames(screen, 1)
	assert_int(screen.turning[place]).is_equal(WgVoltorbFlipScreen.Turn.NONE)
	assert_int(screen.effect).is_equal(WgVoltorbFlipScreen.Effect.POINTS)
	assert_int(screen.effect_place).is_equal(place)


func test_a_card_s_points_play_for_25_frames_then_multiply_the_round_s_coins_in_20() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(0, 2))
	_world.press("ui_accept")
	_frames(screen, 17)
	_sounds.played.clear()
	assert_int(screen.gain()).is_equal(1)
	assert_int(screen.gain_shown).is_equal(0)
	# The turn ends: the effect starts, the coins roll a frame.
	_frames(screen, 1)
	assert_int(screen.effect).is_equal(WgVoltorbFlipScreen.Effect.POINTS)
	assert_int(screen.gain_shown).is_equal(1)
	assert_array(_sounds.played).is_empty()
	_frames(screen, 1)
	assert_array(_sounds.played).is_equal(["voltorb_points"])
	_frames(screen, 5)
	assert_int(screen.effect_drawing).is_equal(0)
	_frames(screen, 1)
	assert_int(screen.effect_drawing).is_equal(1)
	_frames(screen, 18)
	assert_int(screen.effect_drawing).is_equal(3)
	assert_int(screen.effect).is_equal(WgVoltorbFlipScreen.Effect.NONE)
	# The coins roll on from 1 to 3, shown a frame late.
	_frames(screen, 9)
	assert_int(screen.gain_shown).is_equal(1)
	_frames(screen, 1)
	assert_int(screen.gain_shown).is_equal(2)
	_frames(screen, 9)
	assert_int(screen.gain_shown).is_equal(2)
	_frames(screen, 1)
	assert_int(screen.gain_shown).is_equal(3)
	_go(screen, Vector2i(0, 1))
	_turn(screen)
	assert_int(screen.gain()).is_equal(6)
	assert_int(screen.flipped()).is_equal(2)
	assert_int(_world.story.value(&"coins")).is_equal(100)


func test_a_card_worth_1_leaves_the_coins_at_1_the_round_s_first() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(3, 3))
	_world.press("ui_accept")
	_frames(screen, 1 + 17 + 25)
	assert_int(screen.gain()).is_equal(1)
	_frames(screen, 1)
	assert_int(screen.gain_shown).is_equal(1)
	assert_int(screen.step).is_equal(STEP.PLAY)


func test_confirm_on_a_card_face_up_does_nothing() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(3, 3))
	_turn(screen)
	_sounds.played.clear()
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_int(screen.turning[WgVoltorbFlipBoard.place_of(3, 3)]).is_equal(
		WgVoltorbFlipScreen.Turn.NONE
	)
	_frames(screen, 40)
	assert_array(_sounds.played).is_empty()
	assert_int(screen.flipped()).is_equal(1)


func test_a_voltorb_blasts_then_the_round_is_lost_the_level_down_to_the_cards_turned() -> void:
	var screen := await _playing()
	screen.level = 4
	_go(screen, Vector2i(0, 2))
	_turn(screen)
	_go(screen, Vector2i(4, 4))
	_turn(screen)
	_go(screen, Vector2i(1, 0))
	_sounds.played.clear()
	_world.press("ui_accept")
	_frames(screen, 1 + 17)
	assert_int(screen.step).is_equal(STEP.LOST_WAIT)
	assert_int(screen.effect).is_equal(WgVoltorbFlipScreen.Effect.BLAST)
	_frames(screen, 2)
	assert_array(_sounds.played).is_equal(["memorize", "fade 0.5"])
	_frames(screen, 11)
	assert_array(_sounds.played).is_equal(["memorize", "fade 0.5", "voltorb_blast"])
	_frames(screen, 30)
	assert_int(screen.effect).is_equal(WgVoltorbFlipScreen.Effect.NONE)
	_frames(screen, 39)
	assert_int(screen.step).is_equal(STEP.LOST_WAIT)
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.LOST_SOUND)
	_frames(screen, 1)
	assert_array(_sounds.played.slice(3)).is_equal(["voltorb_lost"])
	_frames(screen, 20)
	assert_int(screen.gain()).is_equal(0)
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.LOST_PAUSE)
	assert_int(screen.level).is_equal(2)
	# Every card turned up, without an effect.
	_frames(screen, 17)
	assert_array(screen.faces).not_contains([false])
	assert_int(screen.effect).is_equal(WgVoltorbFlipScreen.Effect.NONE)
	_frames(screen, 118)
	assert_int(screen.step).is_equal(STEP.LOST_PAUSE)
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.LOST_SAY)
	_frames(screen, 1)
	assert_str(await _read()).is_equal("You lost every coin of the round...")
	assert_str(await _read()).is_equal("The game went down to level 2.")
	assert_array(_sounds.played.slice(3)).is_equal(["voltorb_lost", "restore"])
	assert_int(screen.step).is_equal(STEP.INVITE)
	assert_int(_world.story.value(&"coins")).is_equal(100)


func test_a_voltorb_first_leaves_the_level_at_1_said_only_when_it_drops() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(1, 0))
	_world.press("ui_accept")
	# Nothing to roll back: the pause comes 20 frames sooner.
	_frames(screen, 1 + 17 + 43 + 40 + 1 + 1 + 17 + 118)
	assert_int(screen.step).is_equal(STEP.LOST_PAUSE)
	assert_int(screen.level).is_equal(1)
	_frames(screen, 2)
	assert_str(await _read()).is_equal("You lost every coin of the round...")
	assert_int(screen.step).is_equal(STEP.INVITE)


func test_a_card_whose_lines_hide_5_voltorbs_comes_after_the_suspense() -> void:
	var laid := LAID.duplicate()
	for place: int in [15, 20]:
		laid[place] = 0
	# Card (1, 0): its column hides 1, its row 5.
	var screen := await _playing(100, laid)
	_go(screen, Vector2i(1, 1))
	_go(screen, Vector2i(1, 0))
	_sounds.played.clear()
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.SUSPENSE)
	_frames(screen, 1)
	assert_array(_sounds.played).is_equal(["memorize", "fade 0.5"])
	_frames(screen, 20)
	assert_int(screen.step).is_equal(STEP.SUSPENSE_SOUND)
	_frames(screen, 1)
	assert_array(_sounds.played.slice(2)).is_equal(["voltorb_suspense"])
	_frames(screen, 199)
	assert_int(screen.step).is_equal(STEP.SUSPENSE_PAUSE)
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.SUSPENSE_REVEAL)
	_frames(screen, 1)
	assert_array(_sounds.played.slice(3)).is_equal(["restore"])
	assert_int(screen.step).is_equal(STEP.LOST)
	assert_int(screen.turning[WgVoltorbFlipBoard.place_of(1, 0)]).is_equal(
		WgVoltorbFlipScreen.Turn.UP
	)


func test_a_card_worth_points_after_the_suspense_plays_on() -> void:
	var laid := LAID.duplicate()
	for place: int in [19, 20, 21, 22, 23]:
		laid[place] = 0
	# Card (4, 4): its column hides 4 Voltorbs, its row 1.
	var screen := await _playing(100, laid)
	_go(screen, Vector2i(4, 4))
	_world.press("ui_accept")
	_frames(screen, 1 + 1 + 20 + 1 + 200 + 1)
	assert_int(screen.step).is_equal(STEP.PLAY)
	assert_int(screen.turning[WgVoltorbFlipBoard.place_of(4, 4)]).is_equal(
		WgVoltorbFlipScreen.Turn.UP
	)


func test_every_card_worth_2_or_3_turned_the_round_is_won_paid_and_the_level_up() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(0, 1))
	_turn(screen)
	_go(screen, Vector2i(0, 2))
	_sounds.played.clear()
	_turn(screen)
	assert_int(screen.gain()).is_equal(6)
	assert_int(screen.step).is_equal(STEP.WON_SAY)
	_frames(screen, 1)
	assert_array(_sounds.played.slice(1)).is_equal(["voltorb_won"])
	# Nothing runs while a message is said, nor after it for its frames.
	_frames(screen, 60)
	assert_str(await _read()).is_equal("You won!")
	assert_str(await _read()).is_equal("Every card worth 2 or 3 points is turned up...")
	assert_str(await _read()).is_equal("You won 6 coins!")
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.WON_RESET)
	_frames(screen, 20)
	assert_int(_world.story.value(&"coins")).is_equal(106)
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.WON_REVEAL)
	_frames(screen, 20)
	assert_int(screen.gain()).is_equal(0)
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.WON_LEVEL)
	_frames(screen, 17)
	assert_array(screen.faces).not_contains([false])
	assert_str(await _read()).is_equal("The game went up to level 2: the coins are higher.")
	assert_int(screen.level).is_equal(2)
	assert_int(screen.step).is_equal(STEP.INVITE)


func test_the_level_goes_up_to_5_at_most() -> void:
	var screen := await _playing()
	screen.level = 5
	_go(screen, Vector2i(0, 1))
	_turn(screen)
	_go(screen, Vector2i(0, 2))
	_turn(screen)
	_frames(screen, 1)
	await _read()
	await _read()
	await _read()
	_frames(screen, 1 + 20 + 1 + 20 + 1 + 17 + 1)
	assert_int(screen.level).is_equal(5)
	assert_int(screen.step).is_equal(STEP.INVITE)


func test_cancel_asks_to_quit_yes_pockets_the_round_s_coins_the_level_down_to_the_cards_turned(
) -> void:
	var screen := await _playing()
	screen.level = 3
	_go(screen, Vector2i(0, 2))
	_turn(screen)
	_world.press("ui_cancel")
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.QUIT_ASK)
	_frames(screen, 1)
	_world.write()
	assert_str(_world.box_text()).is_equal("Quitting now pockets 3 coins. Quit now?")
	assert_array(_world.choices()).is_equal(["Yes", "No"])
	_world.pick(0)
	await get_tree().process_frame
	assert_str(await _read()).is_equal("You pocketed 3 coins!")
	assert_int(screen.step).is_equal(STEP.QUIT_REVEAL)
	_frames(screen, 20)
	assert_int(_world.story.value(&"coins")).is_equal(103)
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.QUIT_LEVEL)
	_frames(screen, 17)
	assert_array(screen.faces).not_contains([false])
	assert_str(await _read()).is_equal("The game went down to level 1.")
	assert_int(screen.level).is_equal(1)
	assert_int(screen.gain()).is_equal(0)
	assert_int(screen.step).is_equal(STEP.INVITE)


func test_quitting_keeps_the_level_when_as_many_cards_were_turned() -> void:
	var screen := await _playing()
	screen.level = 2
	_go(screen, Vector2i(0, 2))
	_turn(screen)
	_go(screen, Vector2i(3, 3))
	_turn(screen)
	_go(screen, Vector2i(5, 5))
	_world.press("ui_accept")
	_frames(screen, 2)
	await _answer(0)
	await _read()
	_frames(screen, 20 + 1 + 17 + 1)
	assert_int(screen.level).is_equal(2)
	assert_int(screen.step).is_equal(STEP.INVITE)


func test_no_to_quitting_plays_on() -> void:
	var screen := await _playing()
	_world.press("ui_cancel")
	_frames(screen, 2)
	_world.write()
	_world.press("ui_cancel")
	await get_tree().process_frame
	assert_int(screen.step).is_equal(STEP.PLAY)
	assert_bool(screen.is_closed()).is_false()


func test_the_memo_marks_cards_face_down_its_last_row_puts_it_away() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(5, 2))
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_int(screen.memo).is_equal(2)
	assert_bool(screen.is_marking()).is_true()
	_go(screen, Vector2i(4, 2))
	_world.press("ui_accept")
	_frames(screen, 1)
	var place := WgVoltorbFlipBoard.place_of(4, 2)
	assert_int(screen.marks[place]).is_equal(4)
	assert_int(screen.turning[place]).is_equal(WgVoltorbFlipScreen.Turn.NONE)
	_go(screen, Vector2i(5, 0))
	_world.press("ui_accept")
	_frames(screen, 1)
	_go(screen, Vector2i(4, 2))
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_int(screen.marks[place]).is_equal(5)
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_int(screen.marks[place]).is_equal(4)
	_go(screen, Vector2i(5, 4))
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_int(screen.memo).is_equal(-1)
	# A card turned up loses its marks.
	_go(screen, Vector2i(4, 2))
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_int(screen.marks[place]).is_equal(0)


func test_the_memo_marks_no_card_face_up_and_cancel_asks_to_quit_while_marking() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(3, 3))
	_turn(screen)
	_go(screen, Vector2i(5, 3))
	_world.press("ui_accept")
	_frames(screen, 1)
	_go(screen, Vector2i(3, 3))
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_int(screen.marks[WgVoltorbFlipBoard.place_of(3, 3)]).is_equal(0)
	_world.press("ui_cancel")
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.QUIT_ASK)


func test_a_new_round_turns_the_cards_down_then_deals_at_the_level() -> void:
	var screen := await _playing()
	_go(screen, Vector2i(0, 2))
	_turn(screen)
	_world.press("ui_cancel")
	_frames(screen, 2)
	await _answer(0)
	await _read()
	_frames(screen, 20 + 1 + 17 + 1)
	await _answer(0)
	_frames(screen, 1)
	assert_int(screen.turning[0]).is_equal(WgVoltorbFlipScreen.Turn.DOWN)
	assert_bool(screen.veiled).is_true()
	_frames(screen, 16)
	assert_int(screen.step).is_equal(STEP.DEAL)
	_frames(screen, 1)
	assert_array(screen.faces).not_contains([true])
	assert_int(screen.step).is_equal(STEP.PLAY)
	assert_bool(screen.veiled).is_false()
	assert_int(screen.effect).is_equal(WgVoltorbFlipScreen.Effect.NONE)
	assert_int(screen.flipped()).is_equal(0)


func test_keys_are_taken_quietly_none_going_again() -> void:
	var screen := _open()
	assert_bool(screen._repeats("left")).is_false()
	assert_bool(screen._repeats("confirm")).is_false()
	var taken: Array[InputEvent] = []
	_world.screens.input_taken.connect(func(event: InputEvent) -> void: taken.append(event))
	_world.press("ui_left")
	_release("ui_left")
	assert_int(taken.size()).is_equal(2)
	for event in taken:
		assert_bool(event.has_meta(&"quiet")).is_true()


func test_quitting_before_any_card_pockets_nothing_at_once() -> void:
	var screen := await _playing()
	_world.press("ui_cancel")
	_frames(screen, 2)
	await _answer(0)
	assert_str(await _read()).is_equal("You pocketed 0 coins!")
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.QUIT_LEVEL)
	assert_int(_world.story.value(&"coins")).is_equal(100)


func test_a_direction_let_go_during_a_message_is_no_longer_held() -> void:
	var screen := await _playing()
	_world.press("ui_right")
	_world.press("ui_cancel")
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.QUIT_ASK)
	_frames(screen, 9)
	_frames(screen, 1)
	var at := screen.cursor
	_world.write()
	_release("ui_right")
	_world.press("ui_cancel")
	await get_tree().process_frame
	_frames(screen, 30)
	assert_object(screen.cursor).is_equal(at)
	assert_int(screen.step).is_equal(STEP.PLAY)


func test_a_direction_held_when_a_message_ends_moves_the_cursor_as_the_reference_reads_it() -> void:
	var screen := await _playing()
	_world.press("ui_cancel")
	_frames(screen, 2)
	_world.write()
	Input.action_press("ui_right")
	_world.press("ui_cancel")
	await get_tree().process_frame
	Input.action_release("ui_right")
	assert_int(screen.step).is_equal(STEP.PLAY)
	assert_object(screen.cursor).is_equal(Vector2i(1, 0))


func test_play_deals_the_level_s_board() -> void:
	var screen := _open(100, 3)
	screen.level = 2
	_frames(screen, 1)
	await _read()
	_frames(screen, 1)
	assert_str(await _answer(0)).is_equal("Play Voltorb Flip at level 2?")
	_frames(screen, 2)
	assert_int(Array(screen.board.cards).count(0)).is_equal(9)


func test_the_coins_are_the_story_value_given() -> void:
	_world.story.set_value(&"variable_41", 30)
	var screen := (
		_world.screens.open(&"voltorb_flip", {"coins": &"variable_41"}) as WgVoltorbFlipScreen
	)
	screen.set_process(false)
	assert_int(screen.coins_shown).is_equal(30)
	assert_str(str(screen.coins_value)).is_equal("variable_41")


static func _cell(screen: WgVoltorbFlipScreen, cell: Vector2i) -> Control:
	return screen.get_node("Pointer/%d_%d" % [cell.x, cell.y]) as Control


func _pointer_key(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


func test_the_pointer_moves_the_cursor_at_once_onto_a_card_a_memo_row_or_quit() -> void:
	var screen := await _playing()
	assert_that(_cell(screen, Vector2i(3, 2)).get_rect()).is_equal(Rect2(102, 106, 28, 28))
	assert_that(_cell(screen, Vector2i(5, 4)).get_rect()).is_equal(Rect2(166, 170, 28, 28))
	assert_that(_cell(screen, Vector2i(5, 5)).get_rect()).is_equal(Rect2(166, 202, 28, 28))
	Mouse.move_onto(_cell(screen, Vector2i(3, 2)))
	assert_that(screen.cursor).is_equal(Vector2i(3, 2))
	assert_int(screen.cursor_moved).is_equal(-1)
	Mouse.move_onto(_cell(screen, Vector2i(5, 1)))
	assert_that(screen.cursor).is_equal(Vector2i(5, 1))
	Mouse.move_onto(_cell(screen, Vector2i(5, 5)))
	assert_that(screen.cursor).is_equal(Vector2i(5, 5))
	# Gliding at a key, the cursor lands at once under the pointer.
	_world.press("ui_up")
	_frames(screen, 1)
	_release("ui_up")
	assert_int(screen.cursor_moved).is_equal(0)
	Mouse.move_onto(_cell(screen, Vector2i(1, 1)))
	assert_that(screen.cursor).is_equal(Vector2i(1, 1))
	assert_int(screen.cursor_moved).is_equal(-1)
	# Asked to quit: neither the pointer nor a click, even once it plays on.
	_world.press("ui_cancel")
	_frames(screen, 2)
	screen.point_at(Vector2i(4, 4))
	screen.click_on(Vector2i(4, 4))
	assert_that(screen.cursor).is_equal(Vector2i(1, 1))
	_world.write()
	_world.press("ui_cancel")
	await get_tree().process_frame
	assert_int(screen.step).is_equal(STEP.PLAY)
	# No confirm kept for the card under the cursor either.
	for cell: Vector2i in [Vector2i(4, 4), Vector2i(1, 1)]:
		assert_int(screen.turning[WgVoltorbFlipBoard.place_of(cell.x, cell.y)]).is_equal(
			WgVoltorbFlipScreen.Turn.NONE
		)


func test_a_click_does_what_confirm_does_there_lost_while_the_board_holds() -> void:
	var screen := await _playing()
	Mouse.press_on(_cell(screen, Vector2i(0, 2)))
	assert_that(screen.cursor).is_equal(Vector2i(0, 2))
	_frames(screen, 1)
	var turning := WgVoltorbFlipScreen.Turn
	assert_int(screen.turning[WgVoltorbFlipBoard.place_of(0, 2)]).is_equal(turning.UP)
	# Lost while the card turns, as a key's press.
	Mouse.press_on(_cell(screen, Vector2i(0, 3)))
	_frames(screen, 17 + 25 + 20)
	assert_int(screen.turning[WgVoltorbFlipBoard.place_of(0, 3)]).is_equal(turning.NONE)
	assert_bool(screen.faces[WgVoltorbFlipBoard.place_of(0, 3)]).is_false()
	Mouse.press_on(_cell(screen, Vector2i(5, 1)))
	_frames(screen, 1)
	assert_int(screen.memo).is_equal(1)
	Mouse.press_on(_cell(screen, Vector2i(4, 4)))
	_frames(screen, 1)
	assert_int(screen.marks[WgVoltorbFlipBoard.place_of(4, 4)]).is_equal(2)
	Mouse.press_on(_cell(screen, Vector2i(5, 4)))
	_frames(screen, 1)
	assert_int(screen.memo).is_equal(-1)
	Mouse.press_on(_cell(screen, Vector2i(5, 5)))
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.QUIT_ASK)


func test_the_right_button_asks_to_quit_the_wheel_is_no_key() -> void:
	var screen := await _playing()
	for wheel: MouseButton in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		assert_bool(_pointer_key(wheel)).is_false()
	_frames(screen, 10)
	assert_that(screen.cursor).is_equal(Vector2i.ZERO)
	assert_array(screen._held).is_empty()
	assert_bool(_pointer_key(MOUSE_BUTTON_RIGHT)).is_true()
	_frames(screen, 1)
	assert_int(screen.step).is_equal(STEP.QUIT_ASK)
