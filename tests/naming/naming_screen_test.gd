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


func _key(keycode: Key, unicode := 0, ctrl := false, meta := false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.unicode = unicode
	event.ctrl_pressed = ctrl
	event.meta_pressed = meta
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
	# A slot every `slot_width`.
	var places := screen.get_node("Window/Slots").get_children().map(
		func(label: Label) -> float: return label.position.x
	)
	assert_array(places).is_equal([0.0, 16.0, 32.0, 48.0, 64.0, 80.0, 96.0])


func test_no_letter_goes_out_of_its_slot_fifteen_wide_ones_on_the_screen() -> void:
	var screen := _open({"max": 15})
	_type("MWMWMWMWMWMWMWM")
	assert_str(_slots(screen)).is_equal("MWMWMWMWMWMWMWM")
	await get_tree().process_frame
	var window := (screen.get_node("Window") as Control).get_global_rect()
	var end := 0.0
	for label: Label in screen.get_node("Window/Slots").get_children():
		var area := label.get_global_rect()
		# A label grows to hold its text: none has, nor starts before the last ends.
		assert_float(label.get_minimum_size().x).is_less_equal(screen.slot_width)
		assert_float(area.size.x).is_equal(screen.slot_width)
		assert_float(area.position.x).is_greater_equal(end)
		end = area.end.x
	assert_float(end).is_less_equal(window.end.x)


func test_a_name_of_many_letters_narrows_the_slots_to_fit() -> void:
	var screen := _open({"max": 24})
	var slots := screen.get_node("Window/Slots") as Control
	var last := slots.get_child(23) as Label
	assert_float(last.position.x + screen.slot_width).is_less_equal(slots.size.x + 0.01)
	assert_float(screen.slot_width).is_greater(8.0)


func test_a_pokemon_s_icon_its_first_drawing_in_the_character_s_place() -> void:
	# Two drawings of 32 × 32.
	var icon := ImageTexture.create_from_image(Image.create(64, 32, false, Image.FORMAT_RGBA8))
	var plain := _open()
	var foot := (plain.get_node("Window/Character") as TextureRect).position
	plain.close()
	var screen := _open({"name": "Flamon", "icon": icon, "phrase": "What is Flamon's nickname?"})
	var shown := screen.get_node("Window/Character") as TextureRect
	var cut := shown.texture as AtlasTexture
	assert_array([shown.visible, cut.atlas, cut.region, shown.size, shown.position]).is_equal(
		[true, icon, Rect2(0, 0, 32, 32), Vector2(32, 32), foot - Vector2(16, 32)]
	)
	assert_str((screen.get_node("Window/Phrase") as Label).text).is_equal(
		"What is Flamon's nickname?"
	)
	# An icon given alone stays still.
	var drawings: Array[float] = []
	for _step in 8:
		screen._process(0.05)
		drawings.append(cut.region.position.x)
	assert_array(drawings).is_equal([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])


func test_a_pokemon_s_icon_moves_as_on_the_party_screen_still_asleep() -> void:
	var species := WgSpecies.new()
	species.id = &"pichu"
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 40,
			&"attack": 40,
			&"defense": 40,
			&"speed": 40,
			&"special_attack": 40,
			&"special_defense": 40
		}
	)
	form.abilities.assign([&"static"])
	form.pictures[&"icon"] = ImageTexture.create_from_image(
		Image.create(64, 32, false, Image.FORMAT_RGBA8)
	)
	species.forms.append(form)
	_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var pichu := _world.pokemon.make(&"pichu", 5, {"shiny": false})
	# Its HP whole: each drawing 10 / 60 s.
	var screen := _open({"name": "Pichu", "pokemon": pichu})
	var cut := (screen.get_node("Window/Character") as TextureRect).texture as AtlasTexture
	assert_object(cut.atlas).is_same(form.pictures[&"icon"])
	screen._process(0.16)
	assert_float(cut.region.position.x).is_equal(0.0)
	screen._process(0.02)
	assert_float(cut.region.position.x).is_equal(32.0)
	screen._process(1.0 / 6.0)
	assert_float(cut.region.position.x).is_equal(0.0)
	screen.close()
	pichu.status = &"sleep"
	screen = _open({"name": "Pichu", "pokemon": pichu})
	cut = (screen.get_node("Window/Character") as TextureRect).texture as AtlasTexture
	screen._process(1.0)
	assert_float(cut.region.position.x).is_equal(0.0)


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
	# Cmd+V on a Mac.
	for _erased in 6:
		_key(KEY_BACKSPACE)
	_key(KEY_V, 0, false, true)
	assert_array([_slots(screen), screen.is_closed()]).is_equal(["ZedIri", false])


func _joypad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	_world.screens.handle_input(event)


func test_there_is_no_cancel_escape_and_the_cancel_action_change_nothing() -> void:
	var screen := _open({"name": "Lyra", "max": 6})
	_type("Max")
	_key(KEY_ESCAPE)
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	_world.screens.handle_input(cancel)
	_joypad(JOY_BUTTON_B)
	assert_array([_slots(screen), screen.is_closed()]).is_equal(["LyraMa", false])


func test_a_joypad_s_confirm_accepts_the_name_shown() -> void:
	# The engine gives confirm the pad's A (feature 44); added here only if
	# missing, so that the engine's stays.
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	var added := not InputMap.action_has_event("ui_accept", button)
	if added:
		InputMap.action_add_event("ui_accept", button)
	var screen := _open({"name": "Lyra", "max": 6})
	_joypad(JOY_BUTTON_Y)
	assert_bool(screen.is_closed()).is_false()
	_joypad(JOY_BUTTON_A)
	assert_array([screen.is_closed(), screen.result]).is_equal([true, "Lyra"])
	screen = _open({"name": "", "max": 6})
	_type("Max")
	_joypad(JOY_BUTTON_A)
	if added:
		InputMap.action_erase_event("ui_accept", button)
	assert_array([screen.is_closed(), screen.result]).is_equal([true, "Max"])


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


## Runs `commands` as an event of the map starting by itself.
func _run_list(commands: Array[WgEventCommand]) -> void:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.pages = [Events.page(commands, {"trigger": WgEventPage.Trigger.AUTORUN})]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(1.0 / 60.0)


func test_a_list_names_someone_else_in_a_story_value() -> void:
	_world.maps.traveller = _world.walker(Vector2i(3, 3), WgPlayerInput.new())
	_world.trainer.reset()
	_world.trainer.name = "Ethan"
	var named := WgEventNameInput.new()
	named.letters = 5
	named.value = &"rival"
	named.first = "Blue"
	named.sheet = _sheet
	_run_list([named, Events.switch_on(9)] as Array[WgEventCommand])
	var screen := _world.screens.top() as WgNamingScreen
	var character := screen.get_node("Window/Character") as TextureRect
	assert_array([_slots(screen), (character.texture as AtlasTexture).atlas]).is_equal(
		["Blue_", _sheet]
	)
	assert_str((screen.get_node("Window/Phrase") as Label).text).is_not_equal("What is your name?")
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_type("s")
	_key(KEY_ENTER)
	await get_tree().process_frame
	_world.events.advance(1.0 / 60.0)
	(
		assert_array(
			[_world.trainer.name, _world.story.value(&"rival"), _world.story.has(&"switch_9")]
		)
		. is_equal(["Ethan", "Blues", true])
	)
	# Asked again, it starts with the name given.
	_run_list([named] as Array[WgEventCommand])
	assert_str(_slots(_world.screens.top() as WgNamingScreen)).is_equal("Blues")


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
	_run_list([named, Events.switch_on(9)] as Array[WgEventCommand])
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
	# The player's own question.
	assert_str((screen.get_node("Window/Phrase") as Label).text).is_equal("What is your name?")
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	_key(KEY_BACKSPACE)
	_type("y")
	_key(KEY_ENTER)
	await get_tree().process_frame
	_world.events.advance(1.0 / 60.0)
	assert_array([_world.trainer.name, _world.story.has(&"switch_9")]).is_equal(["Ethay", true])
