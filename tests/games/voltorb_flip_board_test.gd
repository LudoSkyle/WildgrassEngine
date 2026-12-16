extends GdUnitTestSuite

# Voltorb Flip's board, as the reference draws and reads it: its Voltorbs,
# never more than four in a line, its points spread to 24, a card worth 2
# taking a third point by chance, its lines' counts and its products.


static func _random(seed_value: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	return random


func test_a_board_holds_its_level_s_voltorbs_and_24_points_four_voltorbs_a_line_at_most() -> void:
	for level in range(1, 6):
		for seed_value: int in range(1, 21):
			var board := WgVoltorbFlipBoard.drawn(level, _random(seed_value))
			var told := "level %d seed %d: %s" % [level, seed_value, board.cards]
			assert_int(board.cards.size()).is_equal(25)
			assert_int(Array(board.cards).count(0)).override_failure_message(told).is_equal(
				5 + 2 * level
			)
			var total := 0
			for line in 5:
				total += board.points_in_column(line)
				(
					assert_int(board.voltorbs_in_column(line))
					. override_failure_message(told)
					. is_less_equal(4)
				)
				(
					assert_int(board.voltorbs_in_row(line))
					. override_failure_message(told)
					. is_less_equal(4)
				)
			assert_int(total).override_failure_message(told).is_equal(24)
			for card in board.cards:
				assert_int(card).is_between(0, 3)


func test_the_places_are_shuffled_any_order_drawn_one_keeping_its_place_too() -> void:
	# One Voltorb, laid on the order's first place: place 0 too, once in a
	# while.
	var places := {}
	for seed_value in 200:
		var board := WgVoltorbFlipBoard.drawn(0, _random(seed_value), 1, 0, 24, 4, [0])
		places[Array(board.cards).find(0)] = true
	assert_bool(places.has(0)).is_true()
	assert_int(places.size()).is_equal(25)


func test_one_seed_draws_one_board() -> void:
	assert_array(Array(WgVoltorbFlipBoard.drawn(3, _random(9)).cards)).is_equal(
		Array(WgVoltorbFlipBoard.drawn(3, _random(9)).cards)
	)
	assert_array(Array(WgVoltorbFlipBoard.drawn(3, _random(9)).cards)).is_not_equal(
		Array(WgVoltorbFlipBoard.drawn(3, _random(10)).cards)
	)


func test_a_card_worth_2_takes_a_third_point_by_its_level_s_chance() -> void:
	var never := WgVoltorbFlipBoard.drawn(1, _random(4), 5, 2, 24, 4, [0, 0])
	assert_int(Array(never.cards).count(3)).is_equal(0)
	assert_int(Array(never.cards).count(2)).is_equal(6)
	var always := WgVoltorbFlipBoard.drawn(1, _random(4), 5, 2, 24, 4, [0, 100])
	assert_int(Array(always.cards).count(3)).is_equal(3)
	assert_int(Array(always.cards).count(2)).is_equal(0)
	# The first card of the order takes the points first: one card worth 3
	# then the next, as the reference's list.
	var some := WgVoltorbFlipBoard.drawn(1, _random(4), 5, 2, 24, 4, [0, 50])
	assert_int(Array(some.cards).count(3) * 2 + Array(some.cards).count(2)).is_equal(6)


func test_no_card_taking_a_point_the_order_is_gone_through_again() -> void:
	# As many Voltorbs as their lines take: 6 cards left, too few for 24
	# points; each goes to 3 however rare a 3, then the rest stays unspread.
	var board := WgVoltorbFlipBoard.drawn(1, _random(2), 18, 1, 24, 4, [0, 1])
	assert_int(Array(board.cards).count(0)).is_equal(19)
	assert_int(Array(board.cards).count(3)).is_equal(6)
	# Without a chance of a 3, each stays at 2.
	var stuck := WgVoltorbFlipBoard.drawn(1, _random(2), 18, 1, 24, 4, [0, 0])
	assert_int(Array(stuck.cards).count(0)).is_equal(19)
	assert_int(Array(stuck.cards).count(2)).is_equal(6)


func test_lines_tell_their_points_and_voltorbs_a_card_s_place_is_its_column_then_row() -> void:
	var laid: Array = []
	for place in 25:
		laid.append([0, 1, 2, 3, 1][place % 5])
	var board := WgVoltorbFlipBoard.of(laid)
	assert_int(WgVoltorbFlipBoard.place_of(2, 3)).is_equal(13)
	assert_int(board.voltorbs_in_column(1)).is_equal(1)
	assert_int(board.points_in_column(1)).is_equal(7)
	assert_int(board.voltorbs_in_row(0)).is_equal(5)
	assert_int(board.points_in_row(0)).is_equal(0)
	assert_int(board.points_in_row(3)).is_equal(15)


func test_the_product_of_the_points_shown_is_0_without_one_1_for_cards_worth_1() -> void:
	var board := WgVoltorbFlipBoard.of(
		[1, 0, 2, 3, 1] + range(20).map(func(_at: int) -> int: return 1)
	)
	var shown: Array[bool] = []
	shown.resize(25)
	shown.fill(false)
	assert_int(board.product(shown)).is_equal(0)
	shown[1] = true
	assert_int(board.product(shown)).is_equal(0)
	shown[0] = true
	assert_int(board.product(shown)).is_equal(1)
	shown[2] = true
	shown[3] = true
	assert_int(board.product(shown)).is_equal(6)
	assert_int(board.product()).is_equal(6)
