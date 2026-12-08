extends GdUnitTestSuite

# Steps at random within a zone or onto a kind of tile (feature 21), as the
# reference's: events and routes built by the tests, advanced frame by frame.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const T := preload("res://tests/support/tile_builder.gd")
const Mover := preload("res://addons/wildgrass/events/mover.gd")

const K := WgMoveStep.Kind

var _world: World
var _sheet: Texture2D


func before_test() -> void:
	seed(21)
	_world = World.new(self)
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A map of ground and `cells`, the player out of the way in a corner.
func _map(cells := {}) -> void:
	var laid := {}
	for x in 12:
		for y in 12:
			laid[Vector2i(x, y)] = T.GROUND
	laid.merge(cells, true)
	_world.map(laid, Vector2i(12, 12))
	var player := _world.walker(Vector2i(11, 11), WgPlayerInput.new())
	_world.maps.traveller = player


## An event on `cell` whose page repeats `step` at `frequency`.
func _wanderer(cell: Vector2i, step: WgMoveStep, frequency := 6, number := 1) -> WgEvent:
	var page := Events.page()
	page.move_type = WgEventPage.MoveType.ROUTE
	page.move_frequency = frequency
	page.move_route = WgMoveRoute.new()
	page.move_route.steps.append(step)
	page.move_route.repeat = true
	page.sheet = _sheet
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.position = _world.tiles.center_of(cell)
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	event.walkers = _world.walkers
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


static func _within(rect: Rect2i) -> WgMoveStep:
	var step := WgMoveStep.new()
	step.kind = K.MOVE_RANDOM_WITHIN
	step.rect = rect
	return step


static func _on_tile(data_name: StringName, value: String) -> WgMoveStep:
	var step := WgMoveStep.new()
	step.kind = K.MOVE_RANDOM_ON_TILE
	step.tile_data = data_name
	step.tile_value = value
	return step


## Advances `frames` frames, each cell `walker` stands on gathered; returns
## how many times it changed cells.
func _watch(walker: WgWalker, frames: int, seen: Array[Vector2i] = []) -> int:
	var moves := 0
	var last := walker.cell
	for frame in frames:
		_world.events.advance(1.0 / 60.0)
		for each in _world.walkers.all():
			each.advance(1.0 / 60.0)
		if not walker.cell in seen:
			seen.append(walker.cell)
		if walker.cell != last:
			moves += 1
			last = walker.cell
	return moves


func test_a_step_at_random_within_a_zone_never_leaves_it_counted_from_the_map_s_origin() -> void:
	_map()
	_world.maps.current.position = Vector2(32, 16)
	# The map's origin is world cell (2, 1): the zone is world cells (5..7, 4..5),
	# the event on (6, 4).
	var event := _wanderer(Vector2i(4, 3), _within(Rect2i(3, 3, 3, 2)))
	var seen: Array[Vector2i] = []
	var moves := _watch(event, 600, seen)
	assert_int(moves).is_greater(5)
	assert_int(seen.size()).is_greater(3)
	for cell in seen:
		(
			assert_bool(Rect2i(5, 4, 3, 2).has_point(cell))
			. override_failure_message(str(cell))
			. is_true()
		)


func test_outside_its_zone_it_steps_toward_its_centre_then_stays_in() -> void:
	_map()
	var event := _wanderer(Vector2i(1, 1), _within(Rect2i(6, 6, 3, 3)))
	# Its centre is (7, 7): each step brings it nearer until it is in.
	var away := 12
	var frames := 0
	while not Rect2i(6, 6, 3, 3).has_point(event.cell) and frames < 1200:
		frames += 1
		_watch(event, 1)
		var now := absi(7 - event.cell.x) + absi(7 - event.cell.y)
		assert_int(now).is_less_equal(away)
		away = now
	assert_int(frames).is_less(1200)
	var seen: Array[Vector2i] = []
	_watch(event, 600, seen)
	for cell in seen:
		(
			assert_bool(Rect2i(6, 6, 3, 3).has_point(cell))
			. override_failure_message(str(cell))
			. is_true()
		)


func test_a_zone_s_centre_is_rounded_down() -> void:
	assert_that(Mover.centre_of(Rect2i(6, 6, 3, 3))).is_equal(Vector2i(7, 7))
	assert_that(Mover.centre_of(Rect2i(6, 1, 2, 4))).is_equal(Vector2i(6, 2))


func test_a_way_out_of_its_zone_is_no_step_and_no_turn() -> void:
	_map()
	var event := _wanderer(Vector2i(4, 4), _within(Rect2i(4, 4, 1, 1)))
	assert_int(_watch(event, 300)).is_equal(0)
	assert_that(event.facing).is_equal(Vector2i.DOWN)


func test_a_blocked_way_inside_its_zone_is_no_step_and_no_turn() -> void:
	_map({Vector2i(5, 4): T.WALL})
	var event := _wanderer(Vector2i(4, 4), _within(Rect2i(4, 4, 2, 1)))
	assert_int(_watch(event, 300)).is_equal(0)
	assert_that(event.facing).is_equal(Vector2i.DOWN)


func test_it_stands_its_frequency_between_steps_within_its_zone() -> void:
	_map()
	var event := _wanderer(Vector2i(5, 5), _within(Rect2i(0, 0, 11, 11)), 3)
	# Frequency 3: 102 ticks standing, a step at speed 3 taking 16: two in 5 s.
	assert_int(_watch(event, 300)).is_equal(2)


func test_a_step_at_random_onto_a_kind_of_tile_stays_on_it() -> void:
	var cells := {}
	for x in range(3, 6):
		for y in range(3, 6):
			cells[Vector2i(x, y)] = T.GRASS
	_map(cells)
	var event := _wanderer(Vector2i(4, 4), _on_tile(&"grass", "true"))
	var seen: Array[Vector2i] = []
	assert_int(_watch(event, 600, seen)).is_greater(5)
	assert_int(seen.size()).is_greater(3)
	for cell in seen:
		(
			assert_bool(Rect2i(3, 3, 3, 3).has_point(cell))
			. override_failure_message(str(cell))
			. is_true()
		)


func test_off_such_a_tile_it_does_not_move() -> void:
	_map({Vector2i(4, 4): T.GRASS, Vector2i(5, 4): T.GRASS})
	var event := _wanderer(Vector2i(4, 5), _on_tile(&"grass", "true"))
	assert_int(_watch(event, 300)).is_equal(0)
	assert_that(event.facing).is_equal(Vector2i.DOWN)


func test_the_routes_service_steps_a_walker_that_moves_by_no_route() -> void:
	_map()
	var walker := _world.walker(Vector2i(1, 1))
	_world.events.routes.step_random_within(walker, Rect2i(6, 1, 3, 3))
	assert_bool(walker.is_moving).is_true()
	assert_that(walker.facing).is_equal(Vector2i.RIGHT)
	assert_bool(_world.events.routes.is_forced(walker)).is_false()
