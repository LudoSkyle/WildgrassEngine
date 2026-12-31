extends GdUnitTestSuite

# The command that opens the mystery gifts' menu: its list waits, and a game
# saved by a gift under a running list loads without the menu, the gift kept.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const EventTests := preload("res://tests/events/events_test.gd")
const Run := preload("res://addons/wildgrass/events/event_run.gd")
const Teller := preload("res://addons/wildgrass/mystery_gift/gift_teller.gd")
const Codes := preload("res://addons/wildgrass/mystery_gift/gift_codes.gd")

const STEP := 1.0 / 60.0

var _world: World


func before_test() -> void:
	Teller.seconds = 0.02
	_build_world()


func after_test() -> void:
	Teller.seconds = 1.0
	_world.root.free()
	_world.cleanup()


## A new session of the game, nothing in it yet.
func _build_world() -> void:
	_world = World.new(self)
	_world.dialogue.config().letters_per_second = 0.0
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.pocket = &"medicine"
	_world.items.register(potion)
	_world.services.mystery_gifts.config().gifts = [
		{
			"giftId": "spring",
			"title": "Spring",
			"code": Codes.fingerprint("spring", "SPRING"),
			"items": [{"id": "potion"}]
		}
	]


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _until(reached: Callable) -> void:
	var start := Time.get_ticks_msec()
	while not reached.call() and Time.get_ticks_msec() - start < 4000:
		_world.events.advance(STEP)
		await get_tree().process_frame
	assert_bool(reached.call()).is_true()


func _until_said(text: String) -> void:
	await _until(
		func() -> bool:
			return _world.dialogue.is_open() and _world.dialogue.box.shown_text() == text
	)
	for _frame in 2:
		await get_tree().process_frame


## Types the gift's code from the menu's first line.
func _type_code() -> void:
	_press("ui_accept")
	assert_object(_world.screens.top()).is_instanceof(WgNamingScreen)
	for letter in "spring":
		var key := InputEventKey.new()
		key.unicode = letter.unicode_at(0)
		key.pressed = true
		_world.screens.handle_input(key)
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	_world.screens.handle_input(enter)


func _commands() -> Array[WgEventCommand]:
	return [WgEventMysteryGift.new(), EventTests.switch_on()] as Array[WgEventCommand]


func _has_gone_on() -> bool:
	return _world.story.has(&"switch_1")


func test_the_list_waits_until_the_player_leaves_the_menu() -> void:
	var run := Run.new(_world.events)
	run.setup(_commands(), null)
	run.advance(STEP)
	assert_object(_world.screens.top()).is_instanceof(WgMysteryGiftScreen)
	run.advance(STEP)
	assert_bool(_has_gone_on()).is_false()
	_press("ui_cancel")
	await get_tree().process_frame
	run.advance(STEP)
	assert_bool(_has_gone_on()).is_true()


func test_without_screens_it_is_reported_and_the_list_goes_on() -> void:
	_world.events.mystery_gifts.screens = null
	var run := Run.new(_world.events)
	run.setup(_commands(), null)
	run.advance(STEP)
	assert_bool(_has_gone_on()).is_true()
	var said := _world.logged.filter(
		func(line: String) -> bool: return line.contains("mystery gifts (no screens)")
	)
	assert_array(said).has_size(1)


func test_a_game_saved_by_a_gift_under_an_event_loads_with_it_the_menu_closed_and_the_event_free(
) -> void:
	await _enter_town()
	_world.save.new_game(1)
	_world.events.start(_giver())
	await _until(func() -> bool: return _world.screens.top() is WgMysteryGiftScreen)
	_type_code()
	await _until(func() -> bool: return _world.screens.top() is WgMysteryGiftOpeningScreen)
	assert_bool(_world.save.has(1)).is_true()
	# The game is quit as the gift opens, started again, then loaded.
	var saved := FileAccess.get_file_as_string(_world.save.path_of(1))
	_world.root.free()
	_world.cleanup()
	_build_world()
	await _enter_town()
	DirAccess.make_dir_recursive_absolute(_world.save.path_of(1).get_base_dir())
	FileAccess.open(_world.save.path_of(1), FileAccess.WRITE).store_string(saved)
	assert_bool(await _world.save.load_game(1)).is_true()
	for _frame in 5:
		_world.events.advance(STEP)
		await get_tree().process_frame
	assert_array(_world.screens.stack()).is_empty()
	assert_bool(_has_gone_on()).is_false()
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	assert_bool(_world.services.mystery_gifts.has_received(&"spring")).is_true()
	# The event is free to start again; the same code gives nothing more.
	_world.events.start(_giver())
	await _until(func() -> bool: return _world.screens.top() is WgMysteryGiftScreen)
	_type_code()
	await _until_said("You have received this gift already.")
	_press("ui_accept")
	await _until_said("Do you want to enter a code again?")
	_press("ui_cancel")
	await _until(func() -> bool: return not _world.dialogue.is_open())
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	_press("ui_cancel")
	await _until(_has_gone_on)


## The player on a map whose event opens the menu, then turns a switch on.
func _enter_town() -> void:
	var build := MapBuilder.new(_world.sandbox)
	var town := build.map(&"harbour", Vector2i(12, 12))
	MapBuilder.spawn(town, "Spawn", Vector2(24, 24))
	var giver := WgEvent.new()
	giver.name = "Giver"
	giver.event_id = 1
	giver.position = Vector2(88, 88)
	giver.pages = [EventTests.page(_commands())]
	town.entities_node().add_child(giver)
	build.save("town", town)
	var player := WgWalker.new()
	player.name = "Player"
	player.walkers = _world.walkers
	_world.maps.traveller = player
	await _world.maps.go_to(&"town", &"Spawn")


func _giver() -> WgEvent:
	return _world.maps.current.get_node("Entities/Giver") as WgEvent
