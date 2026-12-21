extends GdUnitTestSuite

# The line turned on again (`enabled`): back hidden on the traveller's
# cell, or on a map outside, its first one cell behind the traveller, as
# the reference makes its followers anew.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _player: WgWalker
var _map: WgMap


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	for follower: WgFollower in _world.followers.line:
		_world.followers.remove(follower)
		follower.free()
	_world.root.free()
	_world.cleanup()


## A map, outside or not, `walls` on it, the traveller on (5, 5) facing
## down, two followers in line, the line off.
func _field(outside: bool, walls := {}) -> Array[WgFollower]:
	var cells := {}
	for y in 10:
		for x in 10:
			cells[Vector2i(x, y)] = walls.get(Vector2i(x, y), T.GROUND)
	_map = _world.map(cells, Vector2i(10, 10))
	_map.outside = outside
	_player = _world.walker(Vector2i(5, 5))
	_world.maps.traveller = _player
	_player.place_at(Vector2i(5, 5), 0, Vector2i.DOWN)
	var both: Array[WgFollower] = [WgFollower.new(), WgFollower.new()]
	for follower in both:
		_world.followers.add(follower)
		follower.set_process(false)
	_world.followers.enabled = false
	return both


## Where each follower stands and whether it shows.
func _seen(both: Array[WgFollower]) -> Array:
	return both.map(func(follower: WgFollower) -> Array: return [follower.cell, follower.visible])


func test_turned_on_outside_the_first_shows_behind_the_traveller_the_next_under_it() -> void:
	var both := _field(true)
	_world.followers.enabled = true
	assert_array(_seen(both)).is_equal([[Vector2i(5, 4), true], [Vector2i(5, 4), false]])
	assert_that(both[0].facing).is_equal(Vector2i.DOWN)


func test_turned_on_inside_the_line_waits_on_the_traveller_s_cell() -> void:
	var both := _field(false)
	_world.followers.enabled = true
	assert_array(_seen(both)).is_equal([[Vector2i(5, 5), false], [Vector2i(5, 5), false]])


func test_turned_on_outside_with_no_way_behind_the_line_waits_on_the_traveller_s_cell() -> void:
	var both := _field(true, {Vector2i(5, 4): T.WALL})
	_world.followers.enabled = true
	assert_array(_seen(both)).is_equal([[Vector2i(5, 5), false], [Vector2i(5, 5), false]])


func test_the_followers_placed_hook_says_where_the_line_turned_on_stands() -> void:
	var both := _field(false)
	var asked: Array = []
	_world.hooks.add(
		&"followers_placed",
		&"test",
		func(how: StringName, map: WgMap, why: StringName) -> StringName:
			asked.append([how, map == _map, why])
			return &"behind"
	)
	_world.followers.enabled = true
	assert_array(asked).is_equal([[&"waiting", true, &"shown"]])
	assert_array(_seen(both)[0]).is_equal([Vector2i(5, 4), true])
