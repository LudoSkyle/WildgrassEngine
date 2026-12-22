extends GdUnitTestSuite

# An event's height (Studio's `[z=N]`): the player starts it, by the action
# key, bumping into it or stepping on it, only if it meets it.

const World := preload("res://tests/support/walking_world.gd")
const EventsTest := preload("res://tests/events/events_test.gd")

const STEP := 1.0 / 60.0

var _world: World
var _player: WgWalker
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 5))
	_player.facing = Vector2i.UP
	_world.maps.traveller = _player
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## An event numbered `number` on `cell`, raised to `height`, starting by
## `trigger` and turning switch `number` on; `shown`: with a sheet.
func _event(
	cell: Vector2i, number: int, height: int, trigger: WgEventPage.Trigger, shown := true
) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	event.height = height
	var page := EventsTest.page([EventsTest.switch_on(number)], {"trigger": trigger})
	page.sheet = _sheet if shown else null
	event.pages = [page]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func _flags() -> Array[bool]:
	var found: Array[bool] = []
	for number in range(1, 5):
		found.append(_world.story.has(StringName("switch_%d" % number)))
	return found


func _try_all() -> void:
	_player.place_at(Vector2i(5, 5))
	_player.facing = Vector2i.UP
	_world.walkers.interact(_player)
	_world.events.advance(STEP)
	_world.events.triggers.touch_there(_player, Vector2i.RIGHT)
	_world.events.advance(STEP)
	_player.place_at(Vector2i(4, 5))
	_world.events.triggers.touch_here(_player)
	_world.events.advance(STEP)


func test_an_event_raised_out_of_the_player_s_reach_starts_by_nothing_one_near_it_does() -> void:
	var touch := WgEventPage.Trigger.TOUCH
	var events: Array[WgEvent] = [
		_event(Vector2i(5, 4), 1, 5, WgEventPage.Trigger.ACTION),
		_event(Vector2i(6, 5), 2, 5, touch),
		_event(Vector2i(4, 5), 3, 5, touch, false),
		_event(Vector2i(3, 3), 4, 5, WgEventPage.Trigger.EVENT_TOUCH, false),
	]
	_try_all()
	_player.place_at(Vector2i(3, 3))
	_world.events.advance(STEP)
	assert_array(_flags()).is_equal([false, false, false, false])
	for event in events:
		event.height = 2
	_try_all()
	_player.place_at(Vector2i(3, 3))
	_world.events.advance(STEP)
	assert_array(_flags()).is_equal([true, true, true, true])
