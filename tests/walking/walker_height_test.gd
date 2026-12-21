extends GdUnitTestSuite

# A walker's height (Studio's `[z=N]`): raised, it meets only walkers within
# 1 of it, as the reference's characters; a tile's `height` sets it as a
# walker comes onto the tile.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const UP := Vector2i.UP
const DOWN := Vector2i.DOWN
const RIGHT := Vector2i.RIGHT

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A deck on column 2, rows 2 to 4, reached from row 0 by the high ramp on
## row 1; row 0 brings a walker back to its level's height.
func _deck() -> void:
	var map := _world.map({Vector2i(2, 0): T.LEVEL_GROUND})
	T.layer(
		map,
		_world.tile_set,
		{
			Vector2i(2, 1): T.HIGH_RAMP,
			Vector2i(2, 2): T.DECK,
			Vector2i(2, 3): T.DECK,
			Vector2i(2, 4): T.DECK
		}
	)


func _walk(walker: WgWalker, directions: Array[Vector2i]) -> void:
	for direction in directions:
		assert_bool(walker.step(direction)).is_true()
		walker.advance(1.0)


func test_a_height_tile_raises_the_walker_coming_onto_it_and_draws_it_over_its_level() -> void:
	_deck()
	var walker := _world.walker(Vector2i(2, 0))
	assert_bool(walker.step(DOWN)).is_true()
	# Set as the step starts, as the reference's.
	assert_int(walker.height).is_equal(6)
	walker.advance(1.0)
	_walk(walker, [DOWN])
	assert_array([walker.level, walker.height, walker.z_index]).is_equal([1, 6, 3])
	_walk(walker, [UP, UP])
	assert_array([walker.level, walker.height, walker.z_index]).is_equal([0, 0, 0])


func test_a_raised_walker_meets_only_walkers_within_1_of_it() -> void:
	_world.map()
	var high := _world.walker(Vector2i(3, 2))
	high.height = 5
	assert_int(high.z_index).is_equal(1)
	var near := _world.walker(Vector2i(4, 2))
	near.height = 2
	var walker := _world.walker(Vector2i(2, 2))
	assert_object(_world.walkers.at(Vector2i(3, 2), 0, walker)).is_null()
	assert_object(_world.walkers.at(Vector2i(4, 2), 0, walker)).is_same(near)
	# Asked without a walker, the cell's walkers of the level, as before.
	assert_object(_world.walkers.at(Vector2i(3, 2))).is_same(high)
	_walk(walker, [RIGHT])
	assert_bool(walker.step(RIGHT)).is_false()
	assert_that(walker.cell).is_equal(Vector2i(3, 2))
	# One raised is stopped by those within 1 of it only.
	assert_bool(near.step(Vector2i.LEFT)).is_false()


func test_on_a_deck_one_raised_by_its_ramp_is_stopped_by_one_raised_near_it_one_below_passes(
) -> void:
	_deck()
	var blocker := _world.walker(Vector2i(2, 3))
	blocker.height = 5
	var above := _world.walker(Vector2i(2, 0))
	_walk(above, [DOWN, DOWN])
	assert_bool(above.step(DOWN)).is_false()
	assert_that(above.cell).is_equal(Vector2i(2, 2))
	# Under the deck, a walker stands at 0: it passes under the blocker.
	var below := _world.walker(Vector2i(1, 3))
	_walk(below, [RIGHT, RIGHT])
	assert_array([below.cell, below.level]).is_equal([Vector2i(3, 3), 0])


func test_one_not_raised_stands_at_its_deck_s_level_plus_1_and_at_0_under_a_deck() -> void:
	var map := _world.map()
	T.layer(
		map,
		_world.tile_set,
		{Vector2i(2, 1): T.RAMP, Vector2i(2, 2): T.DECK, Vector2i(2, 3): T.DECK}
	)
	var raised := _world.walker(Vector2i(2, 3))
	raised.height = 3
	var above := _world.walker(Vector2i(2, 0))
	_walk(above, [DOWN, DOWN])
	assert_array([above.level, above.height]).is_equal([1, 0])
	# At 2 on the deck, it meets one raised to 3.
	assert_bool(above.step(DOWN)).is_false()
	# At 0 under the deck, it passes under one raised to 2.
	raised.height = 2
	var below := _world.walker(Vector2i(1, 3))
	_walk(below, [RIGHT, RIGHT])
	# On the ground, at 1, one raised to 2 stops it.
	var ground := _world.walker(Vector2i(4, 5))
	ground.height = 2
	_walk(below, [DOWN, DOWN])
	assert_bool(below.step(RIGHT)).is_false()


func test_a_jump_or_a_place_onto_a_height_tile_sets_the_walker_s_height() -> void:
	_deck()
	var walker := _world.walker(Vector2i(4, 0))
	walker.height = 5
	assert_bool(walker.jump_by(Vector2i(-2, 0), 0.5)).is_true()
	assert_int(walker.height).is_equal(0)
	walker.advance(1.0)
	walker.place_at(Vector2i(2, 1), 1)
	assert_int(walker.height).is_equal(6)


func test_a_raised_walker_is_not_jumped_onto_by_one_it_meets() -> void:
	_world.map()
	var high := _world.walker(Vector2i(4, 2))
	high.height = 2
	var walker := _world.walker(Vector2i(2, 2))
	assert_bool(walker.jump_by(Vector2i(2, 0), 0.5)).is_false()
	high.height = 3
	assert_bool(walker.jump_by(Vector2i(2, 0), 0.5)).is_true()


func test_a_follower_put_in_line_takes_its_leader_s_height() -> void:
	_world.map()
	var player := _world.walker(Vector2i(3, 3))
	_world.maps.traveller = player
	player.height = 6
	var follower := WgFollower.new()
	_world.followers.add(follower)
	follower.set_process(false)
	follower.wait_at(player.cell, player.level, player.facing)
	assert_int(follower.height).is_equal(6)
