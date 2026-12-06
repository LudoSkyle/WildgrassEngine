extends GdUnitTestSuite

# The naming screen (feature 24, step 2): opened on the test world's
# screens, typed on with key events, as the reference's.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")

var _world: World
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(8, 8))
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _open(args := {}) -> WgNamingScreen:
	return _world.screens.open(&"naming", args) as WgNamingScreen


func _key(keycode: Key, unicode := 0, ctrl := false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.unicode = unicode
	event.ctrl_pressed = ctrl
	event.pressed = true
	_world.screens.handle_input(event)


func _type(text: String) -> void:
	for letter in text:
		_key(KEY_NONE, letter.unicode_at(0))


func _slots(screen: WgNamingScreen) -> String:
	return "".join(
		screen.get_node("Window/Slots").get_children().map(
			func(label: Label) -> String: return label.text
		)
	)


func test_it_starts_with_the_name_given_its_phrase_hint_and_character() -> void:
	var screen := _open({"name": "Ethan", "max": 7, "character": _sheet})
	(
		assert_array(
			[
				_slots(screen),
				(screen.get_node("Window/Phrase") as Label).text,
				(screen.get_node("Hint/Text") as Label).text
			]
		)
		. is_equal(["Ethan__", "How would you name Ethan?", "Use your keyboard and press ENTER"])
	)
	var cell := (screen.get_node("Window/Character") as TextureRect).texture as AtlasTexture
	assert_array([cell.atlas, cell.region]).is_equal([_sheet, Rect2(0, 0, 16, 16)])


func test_a_pokemon_s_icon_shows_whole_in_the_character_s_place() -> void:
	var icon := ImageTexture.create_from_image(Image.create(32, 32, false, Image.FORMAT_RGBA8))
	var plain := _open()
	var foot := (plain.get_node("Window/Character") as TextureRect).position
	plain.close()
	var screen := _open({"name": "Flamon", "icon": icon, "phrase": "What is Flamon's nickname?"})
	var shown := screen.get_node("Window/Character") as TextureRect
	assert_array([shown.visible, shown.texture, shown.size, shown.position]).is_equal(
		[true, icon, Vector2(32, 32), foot - Vector2(16, 32)]
	)
	assert_str((screen.get_node("Window/Phrase") as Label).text).is_equal(
		"What is Flamon's nickname?"
	)


func test_letters_are_added_up_to_its_most_erased_then_confirmed() -> void:
	var screen := _open({"name": "Ethan", "max": 7})
	_type("Max")
	assert_str(_slots(screen)).is_equal("EthanMa")
	for _erased in 7:
		_key(KEY_BACKSPACE)
	_type("Max")
	# A control character adds nothing.
	_key(KEY_TAB, 9)
	assert_str(_slots(screen)).is_equal("Max____")
	_key(KEY_ENTER)
	assert_array([screen.is_closed(), screen.result]).is_equal([true, "Max"])


func test_a_paste_adds_its_letters_and_confirms_nothing() -> void:
	var screen := _open({"name": "", "max": 6})
	screen.clipboard = func() -> String: return "Zed\nIris"
	_key(KEY_V, 0, true)
	assert_array([_slots(screen), screen.is_closed()]).is_equal(["ZedIri", false])


func test_nothing_typed_keeps_the_name_it_started_with() -> void:
	var screen := _open({"name": "Lyra", "max": 12})
	for _erased in 4:
		_key(KEY_BACKSPACE)
	assert_str(_slots(screen)).is_equal("____________")
	_key(KEY_KP_ENTER)
	assert_array([screen.is_closed(), screen.result]).is_equal([true, "Lyra"])
	# A name longer than its most starts cut.
	var cut := _open({"name": "Christopher", "max": 5})
	_key(KEY_ENTER)
	assert_str(cut.result).is_equal("Chris")


func test_the_next_slot_blinks_every_half_second_and_shows_again_on_a_letter() -> void:
	var screen := _open({"name": "Ed", "max": 4})
	var next: Label = screen.get_node("Window/Slots").get_child(2)
	for _tick in 29:
		screen._process(1.0 / 60.0)
	assert_bool(next.visible).is_true()
	screen._process(1.0 / 60.0)
	assert_bool(next.visible).is_false()
	for _tick in 30:
		screen._process(1.0 / 60.0)
	assert_bool(next.visible).is_true()
	for _tick in 30:
		screen._process(1.0 / 60.0)
	_type("a")
	assert_bool(next.visible).is_true()
	# The blink starts again from the letter typed.
	var after: Label = screen.get_node("Window/Slots").get_child(3)
	for _tick in 29:
		screen._process(1.0 / 60.0)
	assert_bool(after.visible).is_true()
	screen._process(1.0 / 60.0)
	assert_bool(after.visible).is_false()


func test_a_list_names_the_player_and_waits() -> void:
	var player := _world.walker(Vector2i(3, 3), WgPlayerInput.new())
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	sprite.sheet = _sheet
	player.add_child(sprite)
	player.sprite = ^"Sprite"
	_world.maps.traveller = player
	_world.trainer.reset()
	_world.trainer.name = "Ethan"
	var named := WgEventNameInput.new()
	named.letters = 5
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.pages = [
		Events.page(
			[named, Events.switch_on(9)] as Array[WgEventCommand],
			{"trigger": WgEventPage.Trigger.AUTORUN}
		)
	]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(1.0 / 60.0)
	var screen := _world.screens.top() as WgNamingScreen
	assert_object(screen).is_not_null()
	(
		assert_array(
			[
				_slots(screen),
				((screen.get_node("Window/Character") as TextureRect).texture as AtlasTexture).atlas
			]
		)
		. is_equal(["Ethan", _sheet])
	)
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_key(KEY_BACKSPACE)
	_type("y")
	_key(KEY_ENTER)
	await get_tree().process_frame
	_world.events.advance(1.0 / 60.0)
	assert_array([_world.trainer.name, _world.story.has(&"switch_9")]).is_equal(["Ethay", true])
