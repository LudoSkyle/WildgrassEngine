extends GdUnitTestSuite

# The field move bar (feature 36): a band, the Pokémon's picture crossing
# it with its cry, closed by itself; the command that shows it for a party
# Pokémon, the list waiting.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")

var _world: World
var _audio: FakeAudio
var _front: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(8, 8))
	_world.pokemon.reset()
	_front = ImageTexture.create_from_image(Image.create(40, 40, false, Image.FORMAT_RGBA8))
	for id: StringName in [&"lapras", &"seel"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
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
		form.abilities.assign([&"shell_armor"])
		form.female_rate = -1.0
		form.pictures[&"front"] = _front
		species.forms.append(form)
		_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_audio = FakeAudio.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _audio


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _pokemon(id: StringName) -> WgPokemon:
	var made := _world.pokemon.make(id, 20, {"nature": &"hardy"})
	_world.party.add(made)
	return made


func _open(pokemon: WgPokemon) -> WgFieldMoveScreen:
	var screen := _world.screens.open(&"field_move", {"pokemon": pokemon}) as WgFieldMoveScreen
	screen.set_process(false)
	return screen


func test_the_pokemon_crosses_a_band_cries_as_it_stops_and_the_bar_closes_by_itself() -> void:
	var screen := _open(_pokemon(&"lapras"))
	var band := screen.get_node("Band") as CanvasItem
	var picture := screen.get_node("Picture") as TextureRect
	assert_object(picture.texture).is_same(_front)
	assert_array([band.modulate.a, picture.visible]).is_equal([0.0, false])
	screen.advance(0.1)
	assert_float(band.modulate.a).is_equal(1.0)
	screen.advance(0.5)
	# Halfway in: between the right edge and the middle, not cried yet.
	var middle := (screen.size.x - picture.size.x) / 2.0
	assert_bool(picture.visible).is_true()
	assert_float(picture.position.x).is_between(middle + 1.0, screen.size.x - 1.0)
	assert_array(_audio.played).is_empty()
	screen.advance(0.5)
	assert_float(picture.position.x).is_equal_approx(middle, 0.01)
	assert_array(_audio.played).is_equal(["cry lapras 0"])
	screen.advance(0.4)
	assert_float(picture.position.x).is_equal_approx(middle, 0.01)
	screen.advance(0.6)
	assert_float(picture.position.x).is_between(-picture.size.x + 1.0, middle - 1.0)
	screen.advance(0.5)
	assert_array([picture.visible, band.modulate.a, screen.is_closed()]).is_equal(
		[false, 1.0, false]
	)
	screen.advance(0.05)
	assert_float(band.modulate.a).is_equal_approx(0.5, 0.01)
	screen.advance(0.06)
	assert_bool(screen.is_closed()).is_true()
	assert_array(_audio.played).is_equal(["cry lapras 0"])


func test_its_steps_take_the_times_a_game_gives_none_done_at_once() -> void:
	var screen := _open(_pokemon(&"lapras"))
	# Eased: a quarter of the way in, a sixteenth of the way across.
	assert_float(screen.crossed(0.1 + 0.25)).is_equal_approx(0.078125, 0.0001)
	assert_float(screen.crossed(0.1 + 1.5 + 0.75)).is_equal_approx(0.921875, 0.0001)
	screen.fade_in = 0.0
	screen.slide_in = 0.0
	screen.hold = 2.0
	assert_float(screen.length()).is_equal_approx(3.1, 0.0001)
	assert_float(screen.band_alpha(0.0)).is_equal(1.0)
	assert_float(screen.crossed(0.0)).is_equal(0.5)
	assert_float(screen.crossed(1.9)).is_equal(0.5)
	assert_float(screen.crossed(2.5)).is_equal(0.75)
	screen.advance(0.0)
	assert_array(_audio.played).is_equal(["cry lapras 0"])


func test_with_no_pokemon_the_bar_closes_at_once() -> void:
	var screen := _world.screens.open(&"field_move", {})
	assert_bool(screen == null or screen.is_closed()).is_true()


func test_the_bar_takes_every_key_while_it_shows() -> void:
	_open(_pokemon(&"lapras"))
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	assert_bool(_world.screens.handle_input(event)).is_true()


## An autorun event running `commands`.
func _run(commands: Array[WgEventCommand]) -> void:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.pages = [Events.page(commands, {"trigger": WgEventPage.Trigger.AUTORUN})]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	_world.events.advance(1.0 / 60.0)


func test_the_command_shows_the_bar_for_the_party_pokemon_chosen_and_the_list_waits() -> void:
	_pokemon(&"lapras")
	_pokemon(&"seel")
	_world.story.set_value(&"party_chosen", 1)
	var bar := WgEventFieldMove.new()
	bar.index_value = "party_chosen"
	_run([bar, Events.switch_on(9)] as Array[WgEventCommand])
	var screen := _world.screens.top() as WgFieldMoveScreen
	assert_object(screen).is_not_null()
	screen.set_process(false)
	assert_str(screen.pokemon.species).is_equal("seel")
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()
	screen.advance(screen.length())
	await get_tree().process_frame
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_true()


func test_the_command_shows_the_bar_for_the_pokemon_at_its_index() -> void:
	_pokemon(&"lapras")
	_pokemon(&"seel")
	_world.story.set_value(&"party_chosen", 1)
	var bar := WgEventFieldMove.new()
	_run([bar] as Array[WgEventCommand])
	assert_str((_world.screens.top() as WgFieldMoveScreen).pokemon.species).is_equal("lapras")


func test_with_no_pokemon_at_the_index_the_command_logs_and_the_list_goes_on() -> void:
	_pokemon(&"lapras")
	var bar := WgEventFieldMove.new()
	bar.index = 3
	_run([bar, Events.switch_on(9)] as Array[WgEventCommand])
	_world.events.advance(1.0 / 60.0)
	assert_object(_world.screens.top()).is_null()
	assert_bool(_world.story.has(&"switch_9")).is_true()
	assert_str(_world.logged.back()).contains("field move: no Pokémon at 3 in the party")


class FakeAudio:
	extends WgAudioService
	var played: Array = []

	func cry(species: StringName, form := 0, _volume := 1.0, _force := false) -> bool:
		played.append("cry %s %d" % [species, form])
		return true
