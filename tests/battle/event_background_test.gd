extends GdUnitTestSuite

# The background an event chooses for the battles (feature 33, step 9):
# shown over the map's until a warp, unless the `battle` config keeps it.

const World := preload("res://tests/support/battle_screen_world.gd")
const Events := preload("res://tests/events/events_test.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _picture() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))


## Runs `chosen` (null: none) as an event's command.
func _choose(chosen: Texture2D) -> void:
	var command := WgEventBattleBackground.new()
	command.background = chosen
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(1, 1))
	event.pages = [
		Events.page([command] as Array[WgEventCommand], {"trigger": WgEventPage.Trigger.AUTORUN})
	]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(1.0 / 60.0)
	event.free()


## The background a wild battle played now opens on.
func _shown() -> Texture2D:
	if _world.party.all().is_empty():
		_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	_world.stop_on = WgBattleScreen
	await _world.play(_world.wild(_world.make(&"flamon", [&"tackle"], 5)))
	var screen := _world.battle_screen()
	var shown := (screen.get_node(screen.background) as TextureRect).texture
	screen.close()
	# The battle ends as its screen has closed: the map moves again.
	for _frame in 60:
		if not _world.battles.playing:
			break
		await get_tree().process_frame
	return shown


func test_an_event_s_background_over_the_map_s_none_the_map_s_again() -> void:
	var map := _world.map()
	map.battle_background = _picture()
	assert_object(await _shown()).is_same(map.battle_background)
	var chosen := _picture()
	_choose(chosen)
	assert_object(_world.battles.background).is_same(chosen)
	assert_object(await _shown()).is_same(chosen)
	_choose(null)
	assert_object(await _shown()).is_same(map.battle_background)


func test_a_warp_forgets_it_unless_the_config_keeps_it() -> void:
	_world.map()
	var battles: WgBattlesService = _world.battles
	battles.background = _picture()
	_world.maps.covered.emit()
	assert_object(battles.background).is_null()
	battles.config().background_kept_condition = "switch_49"
	battles.background = _picture()
	_world.maps.covered.emit()
	assert_object(battles.background).is_null()
	var kept := _picture()
	battles.background = kept
	_world.story.set_flag(&"switch_49")
	_world.maps.covered.emit()
	assert_object(battles.background).is_same(kept)
	_world.story.clear_flag(&"switch_49")
	_world.maps.covered.emit()
	assert_object(battles.background).is_null()
