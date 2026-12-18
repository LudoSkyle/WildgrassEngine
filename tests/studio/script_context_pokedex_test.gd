extends GdUnitTestSuite

# Studio's words for events' scripts on the Pokédex (`$pokedex`, feature 13):
# a species marked seen, the Pokédex shown and the player's, the species seen
# counted; a species' page shown alone (`show_pokemon`).

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for spec: Array in [[&"latias", 380], [&"latios", 381], [&"rattata", 19]]:
		var species := WgSpecies.new()
		species.id = spec[0]
		species.number = spec[1]
		species.forms.append(WgSpeciesForm.new())
		species.forms.append(WgSpeciesForm.new())
		_world.species.register(species)
	_world.sandbox.write_json("config/pokedex.json", {"dexes": ["regional"]})
	_world.pokedex.register(_dex(&"regional", [&"rattata"]))
	_world.pokedex.register(_dex(&"tower_dex", [&"latias", &"latios"]))
	_world.screens.register(
		&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _dex(id: StringName, species: Array) -> WgDex:
	var dex := WgDex.new()
	dex.id = id
	# Studio's Pokédexes start at 0.
	dex.start = 0
	for entry: StringName in species:
		dex.creatures.append({"species": entry, "form": 0})
	return dex


func test_a_species_forced_is_seen_with_the_pokedex_off_or_out_of_the_one_shown() -> void:
	await _world.run_script('pokedex.mark_seen(&"latios", 1, true)')
	assert_array(_world.pokedex.forms_seen(&"latios")).is_equal([1])


func test_a_species_not_forced_needs_the_pokedex_on_and_in_the_one_shown_or_switch_99() -> void:
	await _world.run_script('pokedex.mark_seen(&"rattata")')
	assert_bool(_world.pokedex.is_seen(&"rattata")).is_false()

	_world.story.set_flag(&"switch_100")
	await _world.run_script('pokedex.mark_seen(&"latias")\npokedex.mark_seen(&"rattata")')
	assert_bool(_world.pokedex.is_seen(&"latias")).is_false()
	assert_bool(_world.pokedex.is_seen(&"rattata")).is_true()

	_world.story.set_flag(&"switch_99")
	await _world.run_script('pokedex.mark_seen(&"latias")')
	assert_bool(_world.pokedex.is_seen(&"latias")).is_true()


func test_the_variant_shown_becomes_the_player_s_an_unknown_one_changing_nothing() -> void:
	await _world.run_script('pokedex.variant = &"nowhere"')
	assert_str(_world.pokedex.dex).is_equal("regional")
	await _world.run_script('pokedex.variant = &"tower_dex"')
	assert_str(_world.pokedex.dex).is_equal("tower_dex")
	assert_array(_world.pokedex.dexes).is_equal([&"regional", &"tower_dex"])
	assert_bool(_world.holds('pokedex.variant == &"tower_dex"', null)).is_true()


func test_a_variant_deleted_leaves_the_player_s_list_but_not_the_last() -> void:
	_world.pokedex.add_dex(&"tower_dex")
	await _world.run_script('pokedex.delete_seen_variant(&"regional")')
	assert_array(_world.pokedex.dexes).is_equal([&"tower_dex"])
	await _world.run_script('pokedex.delete_seen_variant(&"tower_dex")')
	assert_bool(_world.holds('pokedex.seen_variants == [&"tower_dex"]', null)).is_true()


func test_a_species_caught_is_told_any_form_or_one() -> void:
	_world.pokedex.catch(&"latios", 1)
	_world.pokedex.see(&"latias")
	assert_bool(_world.holds('pokedex.creature_caught(&"latios")', null)).is_true()
	assert_bool(_world.holds('pokedex.creature_caught(&"latios", 1)', null)).is_true()
	assert_bool(_world.holds('pokedex.creature_caught(&"latios", 0)', null)).is_false()
	assert_bool(_world.holds('pokedex.creature_caught(&"latias")', null)).is_false()


func test_the_species_seen_are_counted_in_every_pokedex() -> void:
	_world.pokedex.see(&"latias")
	_world.pokedex.see(&"latios", 1)
	_world.pokedex.catch(&"rattata")
	assert_bool(_world.holds("pokedex.pokemon_seen() == 3", null)).is_true()
	assert_bool(_world.holds("pokedex.pokemon_seen() <= 2", null)).is_false()


func test_the_species_caught_are_counted_and_set() -> void:
	_world.pokedex.count_caught(&"latios")
	assert_bool(_world.holds('pokedex.creature_caught_count(&"latios") == 1', null)).is_true()
	await _world.run_script('pokedex.set_creature_caught_count(&"latios", 4)')
	assert_int(_world.pokedex.times_caught(&"latios")).is_equal(4)


## Runs `source` as a list would, without waiting; its run, `[ended]` once
## done.
func _start(source: String, ended: Array) -> _Run:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	var running := func() -> void:
		await run.run_script(source)
		ended.append(true)
	running.call()
	return run


func test_show_pokemon_shows_a_species_page_alone_the_list_waiting_then_two_frames() -> void:
	var ended := []
	var run := _start("await show_pokemon(381, 1)", ended)
	await get_tree().process_frame
	var entry := _world.screens.top() as WgPokedexEntryScreen
	assert_array([entry.alone, entry.row()["species"], entry.row()["form"]]).is_equal(
		[true, &"latios", 1]
	)
	assert_array(ended).is_empty()
	entry.close()
	for _frame in 3:
		await get_tree().process_frame
	assert_array(ended).is_equal([true])
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)


func test_show_pokemon_of_a_pokemon_shows_its_form_and_gender_an_unknown_species_logged() -> void:
	var latias := _world.pokemon.make(&"latias", 5)
	latias.form = 1
	latias.gender = WgPokemon.Gender.FEMALE
	_world.party.receive(latias)
	_start("await show_pokemon(actors.at(0))", [])
	await get_tree().process_frame
	var entry := _world.screens.top() as WgPokedexEntryScreen
	assert_dict(entry.row()).contains_key_value("species", &"latias")
	assert_dict(entry.row()).contains_key_value("form", 1)
	assert_dict(entry.row()).contains_key_value("female", true)
	entry.close()
	_start('await show_pokemon(&"rattata")', [])
	await get_tree().process_frame
	assert_dict((_world.screens.top() as WgPokedexEntryScreen).row()).contains_key_value(
		"species", &"rattata"
	)
	_world.screens.top().close()
	var ended := []
	_start('await show_pokemon(&"mew")', ended)
	await get_tree().process_frame
	assert_array(ended).is_equal([true])
	assert_array(_world.logged_lines("show_pokemon: no species 'mew'")).has_size(1)
