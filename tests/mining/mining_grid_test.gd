extends GdUnitTestSuite

# The mining game's wall: its earth laid in patches, its items and irons
# drawn and laid, each blow's layers and points, the items dug out, as the
# reference.


func _config(items := {}, irons := {}, size := Vector2i(16, 13)) -> WgMiningConfig:
	var config := WgMiningConfig.new()
	config.width = size.x
	config.height = size.y
	if not items.is_empty():
		config.items.assign(items)
	if not irons.is_empty():
		config.irons.assign(irons)
	return config


static func _generators(seed_value := 7) -> Array[RandomNumberGenerator]:
	var made: Array[RandomNumberGenerator] = []
	for index in 4:
		var generator := RandomNumberGenerator.new()
		generator.seed = seed_value * 10 + index
		made.append(generator)
	return made


func _grid(config: WgMiningConfig, seed_value := 7) -> WgMiningGrid:
	return WgMiningGrid.new(config, _generators(seed_value))


## A wall with no items nor irons, its layers all `layer`.
func _bare_wall(layer := 6, size := Vector2i(16, 13)) -> WgMiningGrid:
	var config := _config({}, {}, size)
	var grid := _grid(config)
	grid.layers.fill(layer)
	return grid


static func _piece(id: StringName, layout: Array, at: Vector2i, item := true) -> WgMiningPiece:
	var piece := WgMiningPiece.new(id, layout, 0, item)
	piece.x = at.x
	piece.y = at.y
	piece.placed = true
	return piece


func test_the_earth_is_laid_in_patches_of_6_4_2_and_4_3_6_in_the_hard_mode() -> void:
	for seed_value in 5:
		var grid := _grid(_config(), seed_value)
		grid.build(_config(), [], -1, false)
		for layer in grid.layers:
			assert_array([6, 4, 2]).contains([layer])
		var hard := _grid(_config(), seed_value)
		hard.build(_config(), [], -1, true)
		for layer in hard.layers:
			assert_array([4, 3, 6]).contains([layer])
	# The first patch is the first of the order: one cell, one patch.
	var one := _config({"dot": {"chance": 1, "layout": ["x"], "turns": 0}}, {}, Vector2i(1, 1))
	one.least_items = 0
	one.least_irons = 0
	one.most_irons = 0
	var grid := _grid(one)
	grid.build(one, [], 0, false)
	assert_int(grid.layers_at(Vector2i.ZERO)).is_equal(6)
	var hard := _grid(one)
	hard.build(one, [], 0, true)
	assert_int(hard.layers_at(Vector2i.ZERO)).is_equal(4)


func test_a_patch_spreads_from_its_cell_its_neighbours_taken_less_often_ring_after_ring() -> void:
	# On a long wall, the first patch of 6 covers its cell and, ring after
	# ring, fewer of the next: never a cell of another layer inside it.
	var config := _config({}, {}, Vector2i(40, 1))
	config.layers.assign([6, 4, 2])
	var grid := _grid(config, 3)
	grid.build(config, [], 0, false)
	var sixes := 0
	for layer in grid.layers:
		sixes += 1 if layer == 6 else 0
	assert_int(sixes).is_greater(1)
	assert_bool(grid.layers.has(0)).is_false()
	# Less often each ring: a patch stays small. Its 6 laid one patch in six,
	# it never covers half the wall; a patch taking every ring would.
	for seed_value in 6:
		var wide := _config()
		wide.layers.assign([6, 4, 4, 4, 4, 4])
		var walled := _grid(wide, seed_value)
		walled.build(wide, [], 0, false)
		var covered := 0
		for layer in walled.layers:
			covered += 1 if layer == 6 else 0
		assert_int(covered).is_less(104)


func test_items_are_drawn_by_chance_none_twice_but_one_that_repeats() -> void:
	var two := {
		"a": {"chance": 5, "layout": ["x"], "turns": 0},
		"b": {"chance": 5, "layout": ["x"], "turns": 0},
	}
	for seed_value in 6:
		var config := _config(two)
		var grid := _grid(config, seed_value)
		grid.build(config, [], 2, false)
		var ids: Array = grid.items.map(func(piece: WgMiningPiece) -> String: return str(piece.id))
		ids.sort()
		assert_array(ids).is_equal(["a", "b"])
	var repeating := {"scale": {"chance": 5, "layout": ["x"], "turns": 0, "repeats": true}}
	var config := _config(repeating)
	var grid := _grid(config)
	grid.build(config, [], 3, false)
	assert_int(grid.items.size()).is_equal(3)


func test_a_number_of_items_is_held_between_two_and_five_none_given_drawn_so() -> void:
	var small := {}
	for id: String in ["a", "b", "c", "d", "e", "f"]:
		small[id] = {"chance": 1, "layout": ["x"], "turns": 0}
	for asked: int in [1, 9]:
		var config := _config(small)
		var grid := _grid(config)
		grid.build(config, [], asked, false)
		assert_int(grid.items.size()).is_equal(2 if asked == 1 else 5)
	for seed_value in 8:
		var config := _config(small)
		var grid := _grid(config, seed_value)
		grid.build(config, [], -1, false)
		assert_int(grid.items.size()).is_between(2, 5)


func test_wanted_items_are_buried_the_unknown_left_out_none_left_drawn() -> void:
	var config := _config()
	var grid := _grid(config)
	grid.build(config, [&"potion", &"fire_stone", &"zap_plate"], -1, false)
	var ids: Array = grid.items.map(func(piece: WgMiningPiece) -> String: return str(piece.id))
	ids.sort()
	assert_array(ids).is_equal(["fire_stone", "zap_plate"])
	var many: Array[StringName] = [
		&"blue_shard", &"red_shard", &"green_shard", &"yellow_shard", &"revive", &"star_piece"
	]
	grid = _grid(config)
	grid.build(config, many, -1, false)
	assert_int(grid.items.size()).is_equal(5)
	(
		assert_bool(
			grid.items.any(func(piece: WgMiningPiece) -> bool: return piece.id == &"star_piece")
		)
		. is_false()
	)
	grid = _grid(config)
	grid.build(config, [&"potion"], 3, false)
	assert_int(grid.items.size()).is_equal(3)


func test_pieces_lie_in_the_wall_largest_first_a_cell_clear_after_one_laid() -> void:
	for seed_value in 10:
		var config := _config()
		var grid := _grid(config, seed_value)
		grid.build(config, [], 5, false)
		assert_int(grid.irons.size()).is_between(4, 7)
		var areas: Array = grid.items.map(func(piece: WgMiningPiece) -> int: return piece.area())
		var sorted := areas.duplicate()
		sorted.sort()
		sorted.reverse()
		assert_array(areas).is_equal(sorted)
		var laid := grid.items + grid.irons
		for piece in laid:
			assert_bool(piece.placed).is_true()
			assert_bool(piece.x >= 0 and piece.x + piece.width() <= 16).is_true()
			assert_bool(piece.y >= 0 and piece.y + piece.height() <= 13).is_true()
		for first in laid.size():
			for second in range(first + 1, laid.size()):
				assert_bool(laid[first].blocks(laid[second])).is_false()


func test_a_piece_with_no_place_is_left_out_and_the_next_one_still_laid() -> void:
	# A row of six: the long one leaves no room for the middle one, room for
	# the dot past it.
	var row := {
		"long": {"chance": 1, "layout": ["xxxx"], "turns": 0},
		"mid": {"chance": 1, "layout": ["xxx"], "turns": 0},
		"dot": {"chance": 1, "layout": ["x"], "turns": 0},
	}
	for seed_value in 6:
		var config := _config(row, {}, Vector2i(6, 1))
		config.least_irons = 0
		config.most_irons = 0
		var grid := _grid(config, seed_value)
		grid.build(config, [&"dot", &"mid", &"long"], -1, false)
		var ids: Array = grid.items.map(func(piece: WgMiningPiece) -> StringName: return piece.id)
		assert_array(ids).is_equal([&"long", &"dot"])
		assert_bool(grid.items[1].placed).is_true()


func test_a_piece_turns_clockwise_within_its_turns() -> void:
	var piece := WgMiningPiece.new(&"t", ["xxx", "oxo"], 3)
	piece.turn_to(1)
	assert_array(piece.shape).is_equal([[false, true], [true, true], [false, true]])
	piece.turn_to(2)
	assert_array(piece.shape).is_equal([[false, true, false], [true, true, true]])
	var stiff := WgMiningPiece.new(&"s", ["xxo"], 0)
	stiff.turn_to(2)
	assert_int(stiff.rotation).is_equal(0)
	assert_int(stiff.width()).is_equal(3)


func test_a_piece_laid_keeps_one_after_it_a_cell_away_on_its_right_and_below() -> void:
	var laid := _piece(&"a", ["xx", "xx"], Vector2i(4, 4))
	assert_bool(laid.blocks(_piece(&"b", ["x"], Vector2i(6, 4)))).is_false()
	assert_bool(laid.blocks(_piece(&"b", ["x"], Vector2i(3, 4)))).is_true()
	assert_bool(laid.blocks(_piece(&"b", ["x"], Vector2i(2, 4)))).is_false()
	assert_bool(laid.blocks(_piece(&"b", ["x"], Vector2i(4, 3)))).is_true()
	assert_bool(laid.blocks(_piece(&"b", ["x"], Vector2i(4, 6)))).is_false()
	laid.placed = false
	assert_bool(laid.blocks(_piece(&"b", ["x"], Vector2i(3, 4)))).is_false()


func test_each_tool_takes_its_layers_off_the_cell_and_its_four_neighbours() -> void:
	var grid := _bare_wall()
	grid.hit(Vector2i(5, 5), &"pickaxe")
	assert_int(grid.layers_at(Vector2i(5, 5))).is_equal(4)
	for side: Vector2i in [Vector2i(4, 5), Vector2i(6, 5), Vector2i(5, 4), Vector2i(5, 6)]:
		assert_int(grid.layers_at(side)).is_equal(5)
	assert_int(grid.layers_at(Vector2i(4, 4))).is_equal(6)
	assert_int(grid.points).is_equal(1)
	grid = _bare_wall()
	grid.hit(Vector2i(5, 5), &"mace")
	assert_int(grid.layers_at(Vector2i(5, 5))).is_equal(4)
	assert_int(grid.layers_at(Vector2i(5, 6))).is_equal(4)
	assert_int(grid.points).is_equal(2)
	grid = _bare_wall()
	grid.hit(Vector2i(0, 0), &"dynamite")
	assert_int(grid.layers_at(Vector2i(0, 0))).is_equal(0)
	assert_int(grid.layers_at(Vector2i(1, 0))).is_equal(2)
	assert_int(grid.layers_at(Vector2i(0, 1))).is_equal(2)
	assert_int(grid.points).is_equal(8)


func test_a_bare_cell_hit_takes_points_all_the_same_up_to_the_wall_s() -> void:
	var grid := _bare_wall(1)
	grid.hit(Vector2i(3, 3), &"mace")
	var blow := grid.hit(Vector2i(3, 3), &"mace")
	assert_int(blow.cost).is_equal(2)
	assert_bool(blow.bare).is_true()
	assert_int(grid.points).is_equal(4)
	for each in 7:
		grid.hit(Vector2i(3, 3), &"dynamite")
	assert_int(grid.points).is_equal(60)
	assert_bool(grid.has_fallen()).is_false()
	grid.hit(Vector2i(3, 3), &"dynamite")
	assert_int(grid.points).is_equal(61)
	assert_bool(grid.has_fallen()).is_true()


func test_an_item_whose_cells_are_all_bare_is_dug_out_once() -> void:
	var grid := _bare_wall(2)
	var item := _piece(&"stone", ["xx", "xo"], Vector2i(2, 2))
	var iron := _piece(&"square", ["x"], Vector2i(8, 8), false)
	grid.items.append(item)
	grid.irons.append(iron)
	var blow := grid.hit(Vector2i(2, 2), &"pickaxe")
	assert_object(blow.under).is_same(item)
	assert_bool(blow.bare).is_true()
	assert_array(blow.found).is_empty()
	blow = grid.hit(Vector2i(3, 2), &"pickaxe")
	assert_array(blow.found).is_empty()
	blow = grid.hit(Vector2i(2, 3), &"pickaxe")
	assert_array(blow.found).contains_exactly([item])
	assert_bool(item.revealed).is_true()
	assert_bool(grid.is_dug_out()).is_true()
	blow = grid.hit(Vector2i(2, 3), &"pickaxe")
	assert_array(blow.found).is_empty()
	assert_array(grid.dug).contains_exactly([item])
	# The cell left out of its shape is none of it.
	assert_object(grid.piece_at(Vector2i(3, 3))).is_null()
	blow = grid.hit(Vector2i(8, 8), &"mace")
	assert_object(blow.under).is_same(iron)
