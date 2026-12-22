extends GdUnitTestSuite

# A faced event (feature 21), as a hidden item: showing nothing, it is
# walked over, and only the action key, facing it, starts it.

const World := preload("res://tests/support/walking_world.gd")
const EventsTest := preload("res://tests/events/events_test.gd")

const STEP := 1.0 / 60.0

var _world: World
var _player: WgWalker


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 5), WgPlayerInput.new())
	_player.facing = Vector2i.UP
	_world.maps.traveller = _player


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_showing_nothing_it_blocks_nothing_and_the_player_walks_over_it() -> void:
	var hidden := _faced(Vector2i(5, 4), WgEventPage.Trigger.ACTION)
	assert_object(_world.walkers.at(Vector2i(5, 4))).is_null()
	assert_bool(hidden.is_stepped_on()).is_false()
	assert_bool(_player.step(Vector2i.UP)).is_true()
	_player.advance(1.0)
	_advance()
	assert_that(_player.cell).is_equal(Vector2i(5, 4))
	assert_bool(_flag()).is_false()


func test_showing_a_sheet_it_blocks_as_any_event() -> void:
	var shown := _faced(Vector2i(5, 4), WgEventPage.Trigger.ACTION)
	shown.show_graphic(
		ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8)),
		Vector2i.DOWN,
		0
	)
	assert_object(_world.walkers.at(Vector2i(5, 4))).is_same(shown)
	assert_bool(_player.step(Vector2i.UP)).is_false()


func test_the_action_key_starts_it_faced() -> void:
	_faced(Vector2i(5, 4), WgEventPage.Trigger.ACTION)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_true()


func test_the_action_key_tells_the_walker_only_when_something_answers() -> void:
	var told: Array[int] = []
	_player.interacted.connect(func() -> void: told.append(1))
	_world.walkers.interact(_player)
	assert_array(told).is_empty()
	_faced(Vector2i(5, 4), WgEventPage.Trigger.ACTION)
	_world.walkers.interact(_player)
	assert_array(told).is_equal([1])


func test_the_action_key_never_starts_it_under_the_player() -> void:
	_faced(Vector2i(5, 5), WgEventPage.Trigger.ACTION)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_false()


func test_a_touch_one_never_starts_stepped_on_but_does_faced() -> void:
	_faced(Vector2i(5, 4), WgEventPage.Trigger.TOUCH)
	assert_bool(_player.step(Vector2i.UP)).is_true()
	_player.advance(1.0)
	_advance()
	assert_bool(_flag()).is_false()
	_player.facing = Vector2i.DOWN
	_faced(Vector2i(5, 5), WgEventPage.Trigger.TOUCH, 2)
	_world.walkers.interact(_player)
	_advance()
	assert_bool(_flag()).is_true()


func test_an_event_touch_one_under_the_player_never_starts() -> void:
	_faced(Vector2i(5, 5), WgEventPage.Trigger.EVENT_TOUCH)
	_advance(3)
	assert_bool(_flag()).is_false()


## An event showing nothing on `cell`, faced, whose page starts by
## `trigger` and turns switch 1 on.
func _faced(cell: Vector2i, trigger: WgEventPage.Trigger, number := 1) -> WgEvent:
	var event := WgEvent.new()
	event.faced = true
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	var shown := EventsTest.page([EventsTest.switch_on()], {"trigger": trigger})
	shown.sheet = null
	event.pages = [shown]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func _advance(frames := 1) -> void:
	for _frame in frames:
		_world.events.advance(STEP)


func _flag() -> bool:
	return _world.story.has(&"switch_1")
