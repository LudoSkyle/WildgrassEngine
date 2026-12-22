extends GdUnitTestSuite

# Paths fleeing their target (`away`) or going to a line (`edge`), as the
# reference's paths fleeing a character and to a map's border.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const T := preload("res://tests/support/tile_builder.gd")

const TICK := 1.0 / 60.0

var _world: World
var _player: WgWalker


func before_test() -> void:
	_world = World.new(self)
	# A wall across the middle, open at its ends: x 6, rows 2 to 8.
	var cells := {}
	for row in range(2, 9):
		cells[Vector2i(6, row)] = T.WALL
	_world.map(cells, Vector2i(14, 12))
	_player = _world.walker(Vector2i(9, 5), WgPlayerInput.new())
	_world.maps.traveller = _player


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _event(cell: Vector2i) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event2"
	event.event_id = 2
	event.position = _world.tiles.center_of(cell)
	event.pages = [Events.page([])]
	event.walkers = _world.walkers
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func _walk(walker: WgWalker, target: Variant, options: Dictionary, ticks := 600) -> void:
	_world.events.walk_path(walker, target, options)
	_world.events.routes._movers[walker].path.tick_budget_usec = 1000000000
	for _tick in ticks:
		_world.events.advance(TICK)
		for walking in _world.walkers.all():
			walking.advance(TICK)


static func _gap(one: Vector2i, other: Vector2i) -> int:
	return absi(one.x - other.x) + absi(one.y - other.y)


func test_a_path_away_ends_once_farther_than_its_radius() -> void:
	var event := _event(Vector2i(8, 5))
	_walk(event, _player, {"away": true, "radius": 3})
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_int(_gap(event.cell, _player.cell)).is_equal(4)
	assert_int(event.step_count).is_equal(3)


func test_a_path_away_already_far_enough_takes_no_step() -> void:
	var event := _event(Vector2i(3, 5))
	_walk(event, _player, {"away": true, "radius": 2}, 30)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	assert_int(event.step_count).is_equal(0)
	# Toward it, the same radius walks.
	_walk(event, _player, {"radius": 2})
	assert_int(_gap(event.cell, _player.cell)).is_equal(2)


func test_a_path_to_an_edge_ends_on_its_line_wherever_along_it() -> void:
	var event := _event(Vector2i(8, 5))
	_walk(event, Vector2i(0, 1), {"edge": Vector2i.UP})
	assert_that(event.cell).is_equal(Vector2i(8, 1))
	assert_int(event.step_count).is_equal(4)
	# Round the wall to the line x 3 on the left.
	_walk(event, Vector2i(3, 0), {"edge": Vector2i.LEFT})
	assert_int(event.cell.x).is_equal(3)
	assert_bool(_world.events.routes.is_forced(event)).is_false()
	_walk(event, Vector2i(0, 10), {"edge": Vector2i.DOWN})
	assert_int(event.cell.y).is_equal(10)
	_walk(event, Vector2i(12, 0), {"edge": Vector2i.RIGHT})
	assert_int(event.cell.x).is_equal(12)


func test_an_edge_that_is_no_way_goes_to_the_cell() -> void:
	var event := _event(Vector2i(8, 5))
	_walk(event, Vector2i(10, 7), {"edge": "up"})
	assert_that(event.cell).is_equal(Vector2i(10, 7))
