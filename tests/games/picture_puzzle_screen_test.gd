extends GdUnitTestSuite

# The picture puzzle's screen in Godot's theme, as the reference's ruins
# puzzle: the pieces scattered on the frame's edge, the cursor's steps and
# blinking, a piece taken and laid, their sounds and waits, the puzzle won
# or given up.

const World := preload("res://tests/support/bag_screen_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const TICK := 1.0 / 60.0


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


var _world: World
var _sounds: Sounds


func before_test() -> void:
	_world = World.new(self)
	_sounds = Sounds.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _sounds


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _open(seed_value := 1, picture: Variant = null) -> WgPicturePuzzleScreen:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var screen := (
		_world.screens.open(&"picture_puzzle", {"picture": picture, "random": random})
		as WgPicturePuzzleScreen
	)
	screen.set_process(false)
	return screen


## The screen with only `cells` on its frame, the cursor on `cursor`.
func _set_up(cells: Dictionary[Vector2i, int], cursor := Vector2i.ZERO) -> WgPicturePuzzleScreen:
	var screen := _open()
	screen.cells = cells
	screen.cursor = cursor
	return screen


## Every piece on its place but `left_out`.
static func _solved_but(left_out: int) -> Dictionary[Vector2i, int]:
	var cells: Dictionary[Vector2i, int] = {}
	for piece in 16:
		if piece != left_out:
			cells[WgPicturePuzzleScreen.place_of(piece)] = piece
	return cells


## Runs `screen` `count` frames on.
static func _frames(screen: WgPicturePuzzleScreen, count: int) -> void:
	for each in count:
		screen.advance(TICK)


## A flag set once `screen` closes.
static func _closing(screen: WgScreen) -> Array[bool]:
	var closed: Array[bool] = [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	return closed


func test_the_pieces_fill_the_frame_s_edge_but_its_bottom_row_each_on_its_own_cell() -> void:
	var edge: Array[Vector2i] = []
	for row in 6:
		edge.append(Vector2i(0, row))
		edge.append(Vector2i(5, row))
	for column in range(1, 5):
		edge.append(Vector2i(column, 0))
	var orders: Array[Array] = []
	for seed_value: int in [1, 2, 3]:
		var screen := _open(seed_value)
		assert_array(screen.cells.keys()).contains_exactly_in_any_order(edge)
		assert_array(screen.cells.values()).contains_exactly_in_any_order(range(16))
		assert_int(screen.held).is_equal(-1)
		assert_object(screen.cursor).is_equal(Vector2i.ZERO)
		assert_bool(screen.won).is_false()
		orders.append(edge.map(func(cell: Vector2i) -> int: return screen.cells[cell]))
		screen.close()
	assert_bool(orders[0] != orders[1] or orders[1] != orders[2]).is_true()
	var again := _open(2)
	(
		assert_array(edge.map(func(cell: Vector2i) -> int: return again.cells[cell]))
		. is_equal(orders[1])
	)


func test_a_piece_s_place_is_its_column_then_row_of_the_picture_inside_the_frame() -> void:
	assert_object(WgPicturePuzzleScreen.place_of(0)).is_equal(Vector2i(1, 1))
	assert_object(WgPicturePuzzleScreen.place_of(3)).is_equal(Vector2i(1, 4))
	assert_object(WgPicturePuzzleScreen.place_of(4)).is_equal(Vector2i(2, 1))
	assert_object(WgPicturePuzzleScreen.place_of(15)).is_equal(Vector2i(4, 4))


func test_the_puzzle_is_solved_with_every_piece_on_its_place_only() -> void:
	var screen := _set_up(_solved_but(-1))
	assert_bool(screen.is_solved()).is_true()
	screen.cells = _solved_but(9)
	assert_bool(screen.is_solved()).is_false()
	var swapped := _solved_but(-1)
	swapped[Vector2i(1, 1)] = 1
	swapped[Vector2i(1, 2)] = 0
	screen.cells = swapped
	assert_bool(screen.is_solved()).is_false()
	var moved := _solved_but(15)
	moved[Vector2i(0, 0)] = 15
	screen.cells = moved
	assert_bool(screen.is_solved()).is_false()


func test_the_cursor_steps_as_the_reference_s_down_to_the_bottom_row_from_the_sides_only() -> void:
	for row: Array in [
		[Vector2i(0, 0), Vector2i.UP, false],
		[Vector2i(0, 0), Vector2i.LEFT, false],
		[Vector2i(0, 0), Vector2i.RIGHT, true],
		[Vector2i(0, 0), Vector2i.DOWN, true],
		[Vector2i(5, 2), Vector2i.RIGHT, false],
		[Vector2i(5, 2), Vector2i.LEFT, true],
		[Vector2i(3, 3), Vector2i.UP, true],
		[Vector2i(3, 3), Vector2i.DOWN, true],
		[Vector2i(2, 4), Vector2i.DOWN, false],
		[Vector2i(0, 4), Vector2i.DOWN, true],
		[Vector2i(5, 4), Vector2i.DOWN, true],
		[Vector2i(0, 5), Vector2i.DOWN, false],
		[Vector2i(0, 5), Vector2i.RIGHT, false],
		[Vector2i(5, 5), Vector2i.LEFT, false],
		[Vector2i(5, 5), Vector2i.UP, true],
		[Vector2i(4, 4), Vector2i.RIGHT, true],
	]:
		(
			assert_bool(WgPicturePuzzleScreen.can_step(row[0], row[1]))
			. override_failure_message(str(row))
			. is_equal(row[2])
		)


func test_a_step_sounds_at_once_then_moves_the_cursor_after_7_frames_keys_unread_meanwhile(
) -> void:
	var screen := _set_up({}, Vector2i(2, 2))
	_world.press("ui_right")
	assert_array(_sounds.played).is_equal([&"puzzle_step"])
	assert_object(screen.cursor).is_equal(Vector2i(2, 2))
	_world.press("ui_down")
	_world.press("ui_cancel")
	_frames(screen, 6)
	assert_object(screen.cursor).is_equal(Vector2i(2, 2))
	_frames(screen, 1)
	assert_object(screen.cursor).is_equal(Vector2i(3, 2))
	assert_array(_sounds.played).is_equal([&"puzzle_step"])
	assert_bool(screen.is_closed()).is_false()
	_world.press("ui_left")
	_frames(screen, 7)
	_world.press("ui_up")
	_frames(screen, 7)
	_world.press("ui_down")
	_frames(screen, 7)
	assert_object(screen.cursor).is_equal(Vector2i(2, 2))
	assert_array(_sounds.played).is_equal(
		[&"puzzle_step", &"puzzle_step", &"puzzle_step", &"puzzle_step"]
	)


func test_a_step_barred_does_nothing() -> void:
	var screen := _set_up({}, Vector2i(2, 4))
	_world.press("ui_down")
	_frames(screen, 7)
	assert_object(screen.cursor).is_equal(Vector2i(2, 4))
	assert_array(_sounds.played).is_empty()


func test_a_piece_is_taken_after_6_frames_silently_carried_then_laid_with_its_sound() -> void:
	var screen := _set_up({Vector2i(0, 3): 6, Vector2i(5, 0): 2}, Vector2i(0, 3))
	_world.press("ui_accept")
	_frames(screen, 5)
	assert_int(screen.held).is_equal(-1)
	assert_int(screen.cells.get(Vector2i(0, 3), -1)).is_equal(6)
	_world.press("ui_right")
	_frames(screen, 1)
	assert_int(screen.held).is_equal(6)
	assert_bool(screen.cells.has(Vector2i(0, 3))).is_false()
	assert_array(_sounds.played).is_empty()
	assert_object(screen.cursor).is_equal(Vector2i(0, 3))
	_world.press("ui_right")
	assert_array(_sounds.played).is_equal([&"puzzle_carry"])
	_frames(screen, 7)
	assert_object(screen.cursor).is_equal(Vector2i(1, 3))
	_world.press("ui_accept")
	_frames(screen, 5)
	assert_int(screen.held).is_equal(6)
	_frames(screen, 1)
	assert_int(screen.held).is_equal(-1)
	assert_int(screen.cells[Vector2i(1, 3)]).is_equal(6)
	assert_array(_sounds.played).is_equal([&"puzzle_carry", &"puzzle_lay"])
	assert_bool(screen.won).is_false()


func test_confirm_takes_nothing_from_an_empty_cell_nor_lays_on_a_full_one() -> void:
	var screen := _set_up({Vector2i(0, 0): 1, Vector2i(0, 1): 2}, Vector2i(1, 1))
	_world.press("ui_accept")
	_frames(screen, 6)
	assert_int(screen.held).is_equal(-1)
	screen.cursor = Vector2i(0, 0)
	_world.press("ui_accept")
	_frames(screen, 6)
	assert_int(screen.held).is_equal(1)
	_world.press("ui_down")
	_frames(screen, 7)
	_world.press("ui_accept")
	_frames(screen, 6)
	assert_int(screen.held).is_equal(1)
	assert_int(screen.cells[Vector2i(0, 1)]).is_equal(2)
	assert_array(_sounds.played).is_equal([&"puzzle_carry"])


func test_the_cursor_blinks_without_a_piece_hidden_at_the_20th_frame_shown_at_the_41st() -> void:
	var screen := _set_up({Vector2i(0, 0): 1}, Vector2i(2, 2))
	_frames(screen, 19)
	assert_bool(screen.cursor_shown).is_true()
	_frames(screen, 1)
	assert_bool(screen.cursor_shown).is_false()
	_frames(screen, 20)
	assert_bool(screen.cursor_shown).is_false()
	_frames(screen, 1)
	assert_bool(screen.cursor_shown).is_true()
	_frames(screen, 20)
	assert_bool(screen.cursor_shown).is_false()
	screen.advance(TICK * 21)
	assert_bool(screen.cursor_shown).is_true()


func test_a_step_shows_the_cursor_again_and_starts_its_blinking_over() -> void:
	var screen := _set_up({}, Vector2i(2, 2))
	_frames(screen, 25)
	assert_bool(screen.cursor_shown).is_false()
	_world.press("ui_up")
	_frames(screen, 6)
	assert_bool(screen.cursor_shown).is_false()
	_frames(screen, 1)
	assert_bool(screen.cursor_shown).is_true()
	_frames(screen, 19)
	assert_bool(screen.cursor_shown).is_true()
	_frames(screen, 1)
	assert_bool(screen.cursor_shown).is_false()


func test_a_piece_taken_shows_the_cursor_which_stops_blinking_until_it_is_laid() -> void:
	var screen := _set_up({Vector2i(0, 0): 1}, Vector2i(0, 0))
	_frames(screen, 25)
	_world.press("ui_accept")
	_frames(screen, 6)
	assert_bool(screen.cursor_shown).is_true()
	_frames(screen, 60)
	assert_bool(screen.cursor_shown).is_true()
	_world.press("ui_right")
	_frames(screen, 7)
	_world.press("ui_accept")
	_frames(screen, 6)
	_frames(screen, 19)
	assert_bool(screen.cursor_shown).is_true()
	_frames(screen, 1)
	assert_bool(screen.cursor_shown).is_false()


func test_the_last_piece_laid_wins_its_jingle_then_two_seconds_then_a_key_closes() -> void:
	for key: String in ["ui_accept", "ui_cancel"]:
		_sounds.played.clear()
		var screen := _set_up(_solved_but(10), WgPicturePuzzleScreen.place_of(10))
		screen.held = 10
		var closed := _closing(screen)
		_world.press("ui_accept")
		_frames(screen, 6)
		assert_bool(screen.won).is_true()
		assert_array(_sounds.played).is_equal([&"puzzle_lay", &"puzzle_won"])
		_world.press(key)
		_world.press("ui_left")
		_frames(screen, 119)
		_world.press(key)
		assert_bool(closed[0]).is_false()
		assert_bool(screen.cursor_shown).is_true()
		assert_object(screen.cursor).is_equal(WgPicturePuzzleScreen.place_of(10))
		_frames(screen, 1)
		_world.press("ui_left")
		assert_bool(closed[0]).is_false()
		_world.press(key)
		assert_bool(closed[0]).is_true()
		assert_bool(screen.won).is_true()


func test_a_piece_laid_off_its_place_does_not_win() -> void:
	var screen := _set_up(_solved_but(10), Vector2i(0, 0))
	screen.held = 10
	_world.press("ui_accept")
	_frames(screen, 6)
	assert_bool(screen.won).is_false()
	assert_array(_sounds.played).is_equal([&"puzzle_lay"])


func test_cancel_gives_up_at_once() -> void:
	var screen := _open()
	var closed := _closing(screen)
	_world.press("ui_cancel")
	assert_bool(closed[0]).is_true()
	assert_bool(screen.won).is_false()
	assert_array(_sounds.played).is_empty()


func test_the_picture_is_a_texture_or_a_picture_s_file_none_without() -> void:
	var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	var texture := ImageTexture.create_from_image(image)
	assert_object(_open(1, texture).picture).is_same(texture)
	var path := _world.sandbox.root + "puzzle.png"
	image.save_png(path)
	var read := _open(1, path).picture
	assert_object(read).is_not_null()
	assert_int(read.get_width()).is_equal(96)
	var saved := _world.sandbox.root + "puzzle.res"
	ResourceSaver.save(
		ImageTexture.create_from_image(Image.create(48, 48, false, Image.FORMAT_RGBA8)), saved
	)
	assert_int(_open(1, saved).picture.get_width()).is_equal(48)
	assert_object(_open(1, _world.sandbox.root + "none.png").picture).is_null()
	assert_object(_open(1, "").picture).is_null()
	assert_object(_open().picture).is_null()


func test_without_a_random_the_pieces_are_scattered_anew_each_time() -> void:
	var orders: Array[Array] = []
	for each in 2:
		var screen := _world.screens.open(&"picture_puzzle", {}) as WgPicturePuzzleScreen
		screen.set_process(false)
		assert_int(screen.cells.size()).is_equal(16)
		orders.append(screen.cells.keys())
		var random := RandomNumberGenerator.new()
		random.seed = 7
		screen.scatter(random)
		assert_int(screen.cells.size()).is_equal(16)
	assert_bool(orders[0] != orders[1]).is_true()


func test_each_piece_in_turn_goes_on_the_side_drawn_then_its_cell_drawn() -> void:
	for seed_value: int in [1, 2, 3, 4, 5, 6]:
		var draws := RandomNumberGenerator.new()
		draws.seed = seed_value
		var side := draws.randi_range(0, 2)
		var at := draws.randi_range(0, 5 if side < 2 else 3)
		var first := [Vector2i(0, at), Vector2i(5, at), Vector2i(at + 1, 0)][side] as Vector2i
		assert_int(_open(seed_value).cells[first]).is_equal(0)


func test_no_key_repeats_held_none_sounds_the_engine_s_key_sound() -> void:
	assert_bool(_open()._repeats("left")).is_false()
	var taken: Array[InputEvent] = []
	_world.screens.input_taken.connect(func(event: InputEvent) -> void: taken.append(event))
	_world.press("ui_left")
	_world.press("ui_accept")
	assert_int(taken.size()).is_equal(2)
	for event in taken:
		assert_bool(event.has_meta(&"quiet")).is_true()


func test_the_cursor_does_not_blink_while_waiting() -> void:
	var screen := _set_up({Vector2i(2, 1): 3}, Vector2i(2, 2))
	_frames(screen, 19)
	_world.press("ui_up")
	_frames(screen, 1)
	assert_bool(screen.cursor_shown).is_true()
	_frames(screen, 6 + 19)
	_world.press("ui_accept")
	_frames(screen, 1)
	assert_bool(screen.cursor_shown).is_true()


## The pointer onto `cell`, a few pixels in, or onto `at` on the screen.
func _onto(screen: WgPicturePuzzleScreen, cell: Vector2i, at := Vector2.INF) -> void:
	var place := at if at != Vector2.INF else screen.frame_at + Vector2(cell) * 24 + Vector2(3, 20)
	Mouse.move_onto(screen.get_node("Pointer") as Control, place)


func _click(screen: WgPicturePuzzleScreen, cell: Vector2i, at := Vector2.INF) -> void:
	var place := at if at != Vector2.INF else screen.frame_at + Vector2(cell) * 24 + Vector2(20, 3)
	Mouse.press_on(screen.get_node("Pointer") as Control, place)


func test_the_pointer_puts_the_cursor_on_a_cell_the_arrows_reach_with_a_step_s_sound() -> void:
	var screen := _set_up({Vector2i(0, 0): 1}, Vector2i(2, 2))
	_world.screens.advance(1.0)
	assert_that((screen.get_node("Pointer") as Control).get_rect()).is_equal(
		Rect2(Vector2.ZERO, screen.size)
	)
	_frames(screen, 20)
	assert_bool(screen.cursor_shown).is_false()
	_onto(screen, Vector2i(4, 1))
	assert_object(screen.cursor).is_equal(Vector2i(4, 1))
	assert_bool(screen.cursor_shown).is_true()
	assert_array(_sounds.played).is_equal([&"puzzle_step"])
	# The same cell: nothing more.
	_onto(screen, Vector2i(4, 1), screen.frame_at + Vector2(4 * 24 + 23, 24))
	assert_array(_sounds.played).is_equal([&"puzzle_step"])
	# The bottom row's middle and off the frame: the cursor stays.
	for at: Vector2 in [
		screen.frame_at + Vector2(24 + 1, 5 * 24 + 1),
		screen.frame_at + Vector2(4 * 24 + 23, 5 * 24 + 23),
		screen.frame_at - Vector2(1, 0),
		screen.frame_at - Vector2(0, 1),
		screen.frame_at + Vector2(6 * 24, 10),
		screen.frame_at + Vector2(10, 6 * 24),
	]:
		_onto(screen, Vector2i.ZERO, at)
		assert_object(screen.cursor).is_equal(Vector2i(4, 1))
	_onto(screen, Vector2i(5, 5))
	assert_object(screen.cursor).is_equal(Vector2i(5, 5))
	_onto(screen, Vector2i(0, 5))
	assert_object(screen.cursor).is_equal(Vector2i(0, 5))
	# Carrying a piece: the carry's sound.
	screen.held = 3
	_onto(screen, Vector2i(1, 1))
	assert_array(_sounds.played).is_equal(
		[&"puzzle_step", &"puzzle_step", &"puzzle_step", &"puzzle_carry"]
	)
	# The wheel is nothing, the right button cancel.
	assert_bool(_key(MOUSE_BUTTON_WHEEL_DOWN)).is_false()
	assert_object(screen.cursor).is_equal(Vector2i(1, 1))
	var closed := _closing(screen)
	_key(MOUSE_BUTTON_RIGHT)
	assert_bool(closed[0]).is_true()


func test_a_click_takes_or_lays_on_its_cell_as_confirm_the_pointer_unread_while_busy() -> void:
	var screen := _set_up({Vector2i(0, 3): 6, Vector2i(5, 0): 2}, Vector2i(2, 2))
	_world.screens.advance(1.0)
	_click(screen, Vector2i(0, 3))
	assert_object(screen.cursor).is_equal(Vector2i(0, 3))
	# Busy: neither the pointer nor a click moves the cursor.
	_onto(screen, Vector2i(3, 3))
	_click(screen, Vector2i(3, 3))
	assert_object(screen.cursor).is_equal(Vector2i(0, 3))
	_frames(screen, 6)
	assert_int(screen.held).is_equal(6)
	assert_bool(screen.cells.has(Vector2i(0, 3))).is_false()
	# Nowhere a key reaches: nothing, not laid where the cursor is.
	_click(screen, Vector2i(2, 5))
	_frames(screen, 6)
	assert_object(screen.cursor).is_equal(Vector2i(0, 3))
	assert_int(screen.held).is_equal(6)
	# On a full cell: the cursor there, nothing laid.
	_click(screen, Vector2i(5, 0))
	_frames(screen, 6)
	assert_object(screen.cursor).is_equal(Vector2i(5, 0))
	assert_int(screen.held).is_equal(6)
	_click(screen, Vector2i(1, 3))
	_onto(screen, Vector2i(3, 3))
	_frames(screen, 6)
	assert_int(screen.held).is_equal(-1)
	assert_int(screen.cells[Vector2i(1, 3)]).is_equal(6)
	assert_array(_sounds.played).is_equal(
		[&"puzzle_step", &"puzzle_carry", &"puzzle_carry", &"puzzle_lay"]
	)


func test_won_a_click_anywhere_closes_once_it_waits_for_a_key_the_pointer_unread() -> void:
	var screen := _set_up(_solved_but(10), WgPicturePuzzleScreen.place_of(10))
	_world.screens.advance(1.0)
	screen.held = 10
	var closed := _closing(screen)
	_world.press("ui_accept")
	_frames(screen, 6)
	assert_bool(screen.won).is_true()
	_onto(screen, Vector2i(0, 0))
	_click(screen, Vector2i.ZERO, Vector2(2, 2))
	_frames(screen, 119)
	assert_bool(closed[0]).is_false()
	assert_object(screen.cursor).is_equal(WgPicturePuzzleScreen.place_of(10))
	_frames(screen, 1)
	_click(screen, Vector2i.ZERO, Vector2(2, 2))
	assert_bool(closed[0]).is_true()


## The pointer's `button` as the engine gives it; true if taken.
func _key(button: MouseButton) -> bool:
	return Mouse.key(_world.screens, _world.dialogue, button)
