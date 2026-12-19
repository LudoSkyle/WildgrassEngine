extends GdUnitTestSuite

# Events following events (`follows`, a Studio event's `[follow=ID]`): led
# as the map is built. Maps and events are built by the tests.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")

var _world: World
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	var player := _world.walker(Vector2i(5, 5), WgPlayerInput.new())
	_world.maps.traveller = player
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


static func page() -> WgEventPage:
	return Events.page()


## An event numbered `number` on `cell` of the map shown.
func _event(cell: Vector2i, pages: Array[WgEventPage], shown := true, number := 1) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	for each in pages:
		each.sheet = _sheet if shown else null
	event.pages = pages
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func test_an_event_follows_the_event_of_its_map_it_names_a_step_behind_it() -> void:
	var runner := _event(Vector2i(3, 8), [page()], true, 13)
	var partner := _event(Vector2i(2, 8), [page()], true, 14)
	partner.follows = 13
	var alone := _event(Vector2i(8, 8), [page()], true, 15)
	alone.follows = 15
	var lost := _event(Vector2i(9, 8), [page()], true, 16)
	lost.follows = 40
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	(
		assert_array(
			[
				_world.walkers.led_by(runner),
				_world.walkers.led_by(partner),
				_world.walkers.led_by(alone),
				_world.walkers.led_by(lost),
			]
		)
		. is_equal([partner, null, null, null])
	)
	runner.step(Vector2i.RIGHT)
	runner.advance(runner.step_seconds)
	partner.advance(partner.step_seconds)
	assert_array([runner.cell, partner.cell]).is_equal([Vector2i(4, 8), Vector2i(3, 8)])


func test_an_event_following_itself_keeps_the_one_that_follows_it() -> void:
	# Event 5 linked first, as the map holds it before 20.
	var follower := _event(Vector2i(2, 8), [page()], true, 5)
	follower.follows = 20
	var leader := _event(Vector2i(3, 8), [page()], true, 20)
	leader.follows = 20
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	assert_object(_world.walkers.led_by(leader)).is_same(follower)


func test_an_event_erased_or_following_one_erased_follows_no_one() -> void:
	var leader := _event(Vector2i(3, 8), [page()], true, 1)
	var follower := _event(Vector2i(2, 8), [page()], true, 2)
	follower.follows = 1
	var gone := _event(Vector2i(6, 8), [page()], true, 3)
	var behind_gone := _event(Vector2i(7, 8), [page()], true, 4)
	behind_gone.follows = 3
	_world.events.erase_forever(follower)
	_world.events.erase_forever(gone)
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	assert_array([_world.walkers.led_by(leader), _world.walkers.led_by(gone)]).is_equal(
		[null, null]
	)
