extends GdUnitTestSuite

# The slot machine's screen in Godot's theme, as the reference's: the reels
# shuffled, the bet set and paid, the reels spun and stopped, the rows the
# bet plays paid, the numbers rolling, leaving, and closing without coins.

const World := preload("res://tests/support/bag_screen_world.gd")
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


func _open(coins := 100, seed_value := 1, more := {}) -> WgSlotMachineScreen:
	_world.story.set_value(&"coins", coins)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var args := {"random": random}
	args.merge(more)
	var screen := _world.screens.open(&"slot_machine", args) as WgSlotMachineScreen
	screen.set_process(false)
	return screen


## Reels showing `grid`, its rows top to bottom, each reel still.
static func _showing(screen: WgSlotMachineScreen, grid: Array) -> void:
	for reel in 3:
		var symbols := PackedInt32Array([grid[0][reel], grid[1][reel], grid[2][reel], 0, 0, 0, 0])
		screen.reels[reel] = symbols
		screen.turns[reel] = 0


static func _frames(screen: WgSlotMachineScreen, count: int) -> void:
	for each in count:
		screen.advance(TICK)


## A flag set once `screen` closes.
static func _closing(screen: WgScreen) -> Array[bool]:
	var closed: Array[bool] = [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	return closed


## What `grid` pays at bet `bet`.
func _pays(grid: Array, bet := 1) -> int:
	var screen := _open()
	_showing(screen, grid)
	screen.bet = bet
	var won := screen.payout()
	screen.close()
	return won


func test_each_reel_is_its_seven_symbols_shuffled_all_still_the_bet_1_the_coins_shown() -> void:
	var screen := _open(42, 5)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.BETTING)
	assert_int(screen.bet).is_equal(1)
	assert_int(screen.number_shown).is_equal(1)
	assert_int(screen.coins_shown).is_equal(42)
	var orders: Array = []
	for reel in 3:
		assert_array(Array(screen.reels[reel])).contains_exactly_in_any_order(range(7))
		assert_bool(screen.is_still(reel)).is_true()
		orders.append(Array(screen.reels[reel]))
	assert_bool(orders[0] != orders[1] or orders[1] != orders[2]).is_true()
	var again := _open(42, 5)
	for reel in 3:
		assert_array(Array(again.reels[reel])).is_equal(orders[reel])


func test_the_bet_goes_up_and_down_from_1_to_3_round_its_number_shown_at_once() -> void:
	var screen := _open()
	_world.press("ui_up")
	assert_int(screen.bet).is_equal(2)
	assert_int(screen.number_shown).is_equal(2)
	_world.press("ui_up")
	_world.press("ui_up")
	assert_int(screen.bet).is_equal(1)
	_world.press("ui_down")
	assert_int(screen.bet).is_equal(3)
	assert_int(screen.number_target).is_equal(3)
	assert_array(_sounds.played).is_equal([&"cursor", &"cursor", &"cursor", &"cursor"])
	assert_bool(screen._repeats("up")).is_true()
	assert_bool(screen._repeats("down")).is_true()
	assert_bool(screen._repeats("left")).is_false()
	assert_bool(screen._repeats("confirm")).is_false()


func test_confirm_pays_the_bet_and_spins_the_reels_the_coins_rolling_down() -> void:
	var screen := _open(100)
	_world.press("ui_down")
	_sounds.played.clear()
	_world.press("ui_accept")
	assert_array(_sounds.played).is_equal([&"confirm"])
	assert_int(_world.story.value(&"coins")).is_equal(97)
	assert_int(screen.coins_target).is_equal(97)
	assert_int(screen.coins_shown).is_equal(100)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.SPINNING)
	_frames(screen, 1)
	assert_int(screen.coins_shown).is_equal(97)
	for reel in 3:
		assert_int(screen.turns[reel]).is_equal(7 * 22 - 2)
		assert_bool(screen.is_still(reel)).is_false()


func test_a_bet_the_coins_cannot_pay_sounds_the_buzzer_only() -> void:
	var screen := _open(2)
	_world.press("ui_down")
	_sounds.played.clear()
	_world.press("ui_accept")
	assert_array(_sounds.played).is_equal([&"buzzer"])
	assert_int(_world.story.value(&"coins")).is_equal(2)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.BETTING)


func test_the_reels_turn_at_their_speed_and_stop_on_the_next_symbol_down() -> void:
	var screen := _open(100, 1, {"speed": 3})
	_world.press("ui_accept")
	_frames(screen, 4)
	assert_int(screen.turns[0]).is_equal(154 - 12)
	_world.press("ui_left")
	assert_bool(screen.stopped[0]).is_true()
	_frames(screen, 2)
	assert_int(screen.turns[0]).is_equal(154 - 18)
	_frames(screen, 2)
	assert_int(screen.turns[0]).is_equal(132)
	assert_bool(screen.is_still(0)).is_true()
	_frames(screen, 3)
	assert_int(screen.turns[0]).is_equal(132)
	assert_int(screen.turns[1]).is_equal(154 - 33)


func test_left_up_and_right_stop_the_first_second_and_third_reel_each_once() -> void:
	var screen := _open()
	_world.press("ui_accept")
	_sounds.played.clear()
	assert_bool(screen._repeats("up")).is_false()
	_world.press("ui_up")
	assert_array(screen.stopped).is_equal([false, true, false])
	_world.press("ui_up")
	_world.press("ui_cancel")
	_world.press("ui_accept")
	assert_array(_sounds.played).is_equal([&"cursor"])
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.SPINNING)
	_world.press("ui_right")
	assert_array(screen.stopped).is_equal([false, true, true])
	_world.press("ui_left")
	assert_array(screen.stopped).is_equal([true, true, true])
	assert_int(_sounds.played.count(&"cursor")).is_equal(3)


func test_a_full_row_pays_its_symbol_s_a_full_row_of_cherries_nothing() -> void:
	for row: Array in [[1, 3], [2, 300], [3, 12], [4, 6], [6, 300], [5, 0]]:
		var symbol: int = row[0]
		(
			assert_int(_pays([[0, 1, 2], [symbol, symbol, symbol], [3, 4, 5]]))
			. override_failure_message(str(row))
			. is_equal(row[1])
		)
	assert_int(_pays([[2, 2, 2], [1, 1, 1], [4, 4, 4]], 2)).is_equal(300)


func test_without_a_full_row_one_cherry_pays_2_two_4_mixed_sevens_90() -> void:
	assert_int(_pays([[0, 0, 0], [5, 1, 3], [0, 0, 0]])).is_equal(2)
	assert_int(_pays([[0, 0, 0], [5, 1, 5], [0, 0, 0]])).is_equal(4)
	assert_int(_pays([[0, 0, 0], [2, 6, 2], [0, 0, 0]])).is_equal(90)
	assert_int(_pays([[0, 0, 0], [6, 6, 2], [0, 0, 0]])).is_equal(90)
	assert_int(_pays([[0, 0, 0], [6, 1, 2], [0, 0, 0]])).is_equal(0)
	assert_int(_pays([[1, 1, 1], [1, 2, 3], [1, 1, 1]])).is_equal(0)


func test_a_row_pays_its_best_by_the_machine_s_own_pays() -> void:
	var screen := _open()
	screen.full_pays.erase(2)
	_showing(screen, [[0, 0, 0], [2, 2, 2], [0, 0, 0]])
	assert_int(screen.payout()).is_equal(0)
	screen.mixed_sevens_pay = 1
	screen.bet = 2
	_showing(screen, [[5, 1, 5], [2, 6, 2], [1, 3, 4]])
	assert_int(screen.payout()).is_equal(4)


func test_a_full_row_of_the_first_symbol_spins_again_unless_another_full_row_pays() -> void:
	assert_int(_pays([[3, 3, 4], [0, 0, 0], [5, 5, 1]])).is_equal(-1)
	assert_int(_pays([[3, 3, 3], [0, 0, 0], [5, 1, 1]], 2)).is_equal(12)
	assert_int(_pays([[1, 2, 3], [0, 0, 0], [5, 1, 1]], 2)).is_equal(-1)


func test_a_bet_of_2_plays_the_three_rows_of_3_the_diagonals_too() -> void:
	var top := [[4, 4, 4], [1, 2, 3], [0, 1, 2]]
	assert_int(_pays(top)).is_equal(0)
	assert_int(_pays(top, 2)).is_equal(6)
	var bottom := [[0, 1, 2], [1, 2, 3], [3, 3, 3]]
	assert_int(_pays(bottom, 2)).is_equal(12)
	var down := [[6, 0, 1], [1, 6, 3], [2, 1, 6]]
	assert_int(_pays(down, 2)).is_equal(0)
	assert_int(_pays(down, 3)).is_equal(300)
	var up := [[1, 0, 4], [1, 4, 3], [4, 1, 2]]
	assert_int(_pays(up, 3)).is_equal(6)


func test_the_last_reel_stopped_pays_the_win_shown_then_rolling_back_to_the_bet() -> void:
	var screen := _open(100)
	_world.press("ui_up")
	_world.press("ui_accept")
	_showing(screen, [[0, 1, 2], [2, 2, 2], [3, 4, 5]])
	_world.press("ui_left")
	_world.press("ui_up")
	assert_int(_world.story.value(&"coins")).is_equal(98)
	_world.press("ui_right")
	assert_int(_world.story.value(&"coins")).is_equal(398)
	assert_int(screen.coins_target).is_equal(398)
	assert_int(screen.number_shown).is_equal(300)
	assert_int(screen.number_target).is_equal(2)
	_frames(screen, 1)
	assert_int(screen.number_shown).is_equal(297)
	assert_int(screen.coins_shown).is_equal(103)
	_frames(screen, 98)
	assert_int(screen.number_shown).is_equal(3)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.SPINNING)
	_frames(screen, 1)
	assert_int(screen.number_shown).is_equal(2)
	assert_int(screen.coins_shown).is_equal(398)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.SPINNING)
	_frames(screen, 1)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.BETTING)


func test_a_free_spin_sets_the_reels_turning_again_no_coin_paid() -> void:
	var screen := _open(100)
	_world.press("ui_accept")
	_showing(screen, [[1, 2, 3], [0, 0, 0], [3, 4, 5]])
	_world.press("ui_left")
	_world.press("ui_up")
	_world.press("ui_right")
	assert_array(screen.stopped).is_equal([false, false, false])
	assert_int(_world.story.value(&"coins")).is_equal(99)
	assert_int(screen.number_shown).is_equal(1)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.SPINNING)


func test_nothing_won_shows_0_rolling_back_to_the_bet() -> void:
	var screen := _open(100)
	_world.press("ui_accept")
	_showing(screen, [[1, 2, 3], [1, 2, 3], [3, 4, 5]])
	_world.press("ui_left")
	_world.press("ui_up")
	_world.press("ui_right")
	assert_int(screen.number_shown).is_equal(0)
	assert_int(screen.number_target).is_equal(1)
	assert_int(_world.story.value(&"coins")).is_equal(99)


func test_the_last_coin_lost_the_machine_closes_once_the_numbers_are_still() -> void:
	var screen := _open(1)
	var closed := _closing(screen)
	_world.press("ui_accept")
	_showing(screen, [[1, 2, 3], [1, 2, 3], [3, 4, 5]])
	_world.press("ui_left")
	_world.press("ui_up")
	_world.press("ui_right")
	_frames(screen, 2)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.BETTING)
	assert_bool(closed[0]).is_false()
	_frames(screen, 1)
	assert_bool(closed[0]).is_true()


func test_opened_without_coins_it_closes_at_once() -> void:
	var closed := _closing(_open(0))
	assert_bool(closed[0]).is_false()
	(_world.screens.top() as WgSlotMachineScreen).advance(TICK)
	assert_bool(closed[0]).is_true()


func test_cancel_or_the_quit_button_leaves_while_betting_only() -> void:
	var screen := _open()
	var closed := _closing(screen)
	_world.press("ui_accept")
	screen.click_quit()
	assert_bool(closed[0]).is_false()
	_sounds.played.clear()
	var button := screen.get_node("Quit") as Button
	assert_str(button.text).is_equal("wg.slot_machine.quit")
	var other := _open()
	var other_closed := _closing(other)
	(other.get_node("Quit") as Button).pressed.emit()
	assert_bool(other_closed[0]).is_true()
	assert_array(_sounds.played).is_equal([&"cancel"])
	var third := _open()
	var third_closed := _closing(third)
	_world.press("ui_cancel")
	assert_bool(third_closed[0]).is_true()


func test_the_coins_are_the_story_value_given() -> void:
	_world.story.set_value(&"variable_41", 7)
	var screen := _open(100, 1, {"coins": &"variable_41"})
	assert_int(screen.coins_shown).is_equal(7)
	_world.press("ui_accept")
	assert_int(_world.story.value(&"variable_41")).is_equal(6)
	assert_int(_world.story.value(&"coins")).is_equal(100)


func test_a_reel_may_keep_a_symbol_in_its_place_as_any_order_is_drawn() -> void:
	var kept := 0
	for seed_value: int in range(1, 11):
		var screen := _open(100, seed_value)
		for reel in 3:
			for at in 7:
				if screen.reels[reel][at] == at:
					kept += 1
		screen.close()
	assert_int(kept).is_greater(0)


func test_a_bet_waits_for_both_numbers_still() -> void:
	var screen := _open(100)
	_world.press("ui_accept")
	_frames(screen, 1)
	_showing(screen, [[1, 2, 3], [1, 2, 3], [3, 4, 1]])
	_world.press("ui_left")
	_world.press("ui_up")
	_world.press("ui_right")
	assert_int(screen.coins_shown).is_equal(99)
	_frames(screen, 1)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.SPINNING)
	assert_int(screen.number_shown).is_equal(1)
	_frames(screen, 1)
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.BETTING)


func test_a_bet_waits_for_every_reel_still() -> void:
	var screen := _open(100)
	_world.press("ui_accept")
	_frames(screen, 1)
	for reel in 3:
		screen.reels[reel] = PackedInt32Array(
			[reel + 1, reel + 1, reel + 1, reel + 1, reel + 1, reel + 1, reel + 1]
		)
	_world.press("ui_left")
	_world.press("ui_up")
	_world.press("ui_right")
	assert_int(screen.number_shown).is_equal(0)
	_frames(screen, 9)
	assert_int(screen.number_shown).is_equal(1)
	assert_bool(screen.is_still(0)).is_false()
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.SPINNING)
	_frames(screen, 2)
	assert_bool(screen.is_still(0)).is_true()
	assert_int(screen.stage).is_equal(WgSlotMachineScreen.Stage.BETTING)


func test_every_key_is_taken_quietly() -> void:
	var screen := _open()
	var taken: Array[InputEvent] = []
	_world.screens.input_taken.connect(func(event: InputEvent) -> void: taken.append(event))
	_world.press("ui_up")
	_world.press("ui_accept")
	_world.press("ui_left")
	assert_int(taken.size()).is_equal(3)
	for event in taken:
		assert_bool(event.has_meta(&"quiet")).is_true()
	assert_int(screen.bet).is_equal(2)


func _pointer_key(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


func test_the_right_button_leaves_while_betting_only_the_wheel_is_no_key() -> void:
	var screen := _open()
	var closed := _closing(screen)
	for wheel: MouseButton in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		assert_bool(_pointer_key(wheel)).is_false()
	assert_int(screen.bet).is_equal(1)
	_world.press("ui_accept")
	# Spinning: the wheel stops no reel, the right button leaves not.
	assert_bool(_pointer_key(MOUSE_BUTTON_WHEEL_UP)).is_false()
	assert_bool(screen.stopped[1]).is_false()
	_sounds.played.clear()
	assert_bool(_pointer_key(MOUSE_BUTTON_RIGHT)).is_true()
	assert_bool(closed[0]).is_false()
	var other := _open()
	var other_closed := _closing(other)
	assert_bool(_pointer_key(MOUSE_BUTTON_RIGHT)).is_true()
	assert_bool(other_closed[0]).is_true()
	assert_array(_sounds.played).is_equal([&"cancel"])
