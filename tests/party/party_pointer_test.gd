extends GdUnitTestSuite

# The party screen's pointer (features 25 and 44): the mouse as Godot sends
# it over the engine's places, the message box written at once.

const World := preload("res://tests/support/walking_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const MOVE_KEY := "test_party_pointer_move"
const ITEM_KEY := "test_party_pointer_move_item"

var _world: World
var _sounds: Sounds
var _names := Translation.new()


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.sandbox.write_json(
		"config/party.json", {"actions": {"move": MOVE_KEY, "move_item": ITEM_KEY}}
	)
	for action: String in [MOVE_KEY, ITEM_KEY]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_names.locale = "en"
	var icon := ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	for id: StringName in [&"pichu", &"eevee", &"ralts"]:
		_names.add_message("test.species.%s" % id, String(id).capitalize())
		var species := WgSpecies.new()
		species.id = id
		species.name = "test.species.%s" % id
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
		form.female_rate = -1.0
		form.pictures[&"icon"] = icon
		species.forms.append(form)
		_world.species.register(species)
	TranslationServer.add_translation(_names)
	var tackle := WgMove.new()
	tackle.id = &"tackle"
	tackle.name = "Tackle"
	tackle.pp = 35
	_world.moves.register(tackle)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.name = "Potion"
	potion.pocket = &"medicine"
	potion.holdable = true
	_world.items.register(potion)
	_sounds = Sounds.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _sounds


func after_test() -> void:
	TranslationServer.remove_translation(_names)
	for action: String in [MOVE_KEY, ITEM_KEY]:
		InputMap.erase_action(action)
	_world.root.free()
	_world.cleanup()


## The party, in order; `held`: the index of the one holding a Potion.
func _party(species: Array[StringName], held := -1) -> void:
	for at in species.size():
		var pokemon := _world.pokemon.make(species[at], 10, {"moves": [&"tackle"]})
		if at == held:
			pokemon.held_item = &"potion"
		_world.party.add(pokemon)


## Opened, laid out: the places where the mouse finds them.
func _open() -> WgPartyScreen:
	var screen := _world.screens.open(&"party", {}) as WgPartyScreen
	await get_tree().process_frame
	return screen


func _place(screen: WgPartyScreen, at: int) -> WgPartyPlace:
	return screen.get_node("Places").get_child(at) as WgPartyPlace


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


## The pointer's `button` pressed, as the engine gives it to the top screen.
func _button(button: MouseButton) -> bool:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return _world.screens.handle_pointer_key(event, _world.dialogue.config().actions)


func _species() -> Array:
	return _world.party.all().map(func(made: WgPokemon) -> StringName: return made.species)


func test_the_pointer_moves_the_cursor_and_a_click_asks_what_to_do_there() -> void:
	_party([&"pichu", &"eevee", &"ralts"])
	var screen := await _open()
	Mouse.move_onto(_place(screen, 2))
	Mouse.move_onto(_place(screen, 2))
	assert_array([screen.index, _sounds.played]).is_equal([2, [&"cursor"]])
	assert_that((screen.get_node("Cursor") as Control).position).is_equal(
		_place(screen, 2).position - Vector2(1, 1)
	)
	# Past the party or before it, nothing.
	screen.point_at(3)
	screen.point_at(-1)
	screen.click_on(3)
	screen.click_on(-1)
	assert_array([screen.index, _sounds.played]).is_equal([2, [&"cursor"]])
	# A click on a place not under the cursor: there, asked about, as confirm.
	Mouse.press_on(_place(screen, 1))
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	assert_str(_world.dialogue.box.shown_text()).is_equal("Do what with Eevee?")
	assert_array([screen.index, _sounds.played]).is_equal([1, [&"cursor", &"confirm"]])
	# While it asks, the places do nothing.
	screen.point_at(0)
	screen.click_on(2)
	assert_array([screen.index, _sounds.played]).is_equal([1, [&"cursor", &"confirm"]])


func test_a_click_moves_a_pokemon_and_a_click_refused_buzzes_alone() -> void:
	_party([&"pichu", &"eevee", &"ralts"], 0)
	var screen := await _open()
	# Holding none: refused, the buzzer, the key taken quietly.
	_press(ITEM_KEY)
	_press("ui_right")
	_press("ui_accept")
	assert_int(screen.step).is_equal(WgPartyScreen.Step.ITEM_WHICH)
	_sounds.played.clear()
	# A click after it has its own sound.
	screen.click_on(0)
	assert_array([screen.step, _sounds.played]).is_equal(
		[WgPartyScreen.Step.ITEM_WHERE, [&"confirm"]]
	)
	_press("ui_cancel")
	_press(MOVE_KEY)
	screen.click_on(0)
	assert_int(screen.step).is_equal(WgPartyScreen.Step.MOVE_WHERE)
	# On itself: the buzzer alone.
	_sounds.played.clear()
	screen.click_on(0)
	assert_array([_species(), _sounds.played]).is_equal(
		[[&"pichu", &"eevee", &"ralts"], [&"buzzer"]]
	)
	screen.click_on(2)
	assert_array(_species()).is_equal([&"ralts", &"eevee", &"pichu"])
	assert_int(screen.index).is_equal(2)


func test_the_mouse_moves_a_pokemon_its_places_made_again_under_the_click() -> void:
	_party([&"pichu", &"eevee", &"ralts"])
	var screen := await _open()
	var holder := screen.get_node("Places")
	_press(MOVE_KEY)
	# The place under the cursor, pointed at, then clicked.
	Mouse.move_onto(_place(screen, 0))
	Mouse.press_on(_place(screen, 0))
	assert_int(screen.step).is_equal(WgPartyScreen.Step.MOVE_WHERE)
	var clicked := _place(screen, 2)
	Mouse.press_on(clicked)
	assert_array(_species()).is_equal([&"ralts", &"eevee", &"pichu"])
	assert_int(holder.get_child_count()).is_equal(3)
	# The old places freed once the click is over.
	await get_tree().process_frame
	assert_bool(is_instance_valid(clicked)).is_false()
	Mouse.move_onto(_place(screen, 1))
	assert_array([screen.index, holder.get_child_count()]).is_equal([1, 3])


func test_a_pokemon_added_while_open_has_its_place_on_the_pointer_too() -> void:
	_party([&"pichu"])
	var screen := await _open()
	_party([&"eevee"])
	await get_tree().process_frame
	Mouse.move_onto(_place(screen, 1))
	assert_int(screen.index).is_equal(1)
	Mouse.move_onto(_place(screen, 0))
	assert_int(screen.index).is_equal(0)


func test_the_wheel_goes_a_column_the_right_button_cancels_closed_nothing() -> void:
	_party([&"pichu", &"eevee", &"ralts"])
	var screen := await _open()
	assert_bool(_button(MOUSE_BUTTON_WHEEL_DOWN)).is_true()
	assert_int(screen.index).is_equal(2)
	assert_bool(_button(MOUSE_BUTTON_WHEEL_UP)).is_true()
	assert_int(screen.index).is_equal(0)
	assert_bool(_button(MOUSE_BUTTON_RIGHT)).is_true()
	assert_bool(screen.is_closed()).is_true()
	_sounds.played.clear()
	screen.point_at(1)
	screen.click_on(1)
	assert_array([screen.index, _sounds.played]).is_equal([0, []])
