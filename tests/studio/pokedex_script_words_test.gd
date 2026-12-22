extends GdUnitTestSuite

# Studio's `$pokedex` words (feature 13): on or off, national or not, a
# species caught or taken back, its forms as bits, the species defeated and
# caught counted, the species of a Pokédex counted.

const World := preload("res://tests/studio/support/studio_script_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for spec: Array in [[&"latias", 380], [&"latios", 381], [&"rattata", 19]]:
		var species := WgSpecies.new()
		species.id = spec[0]
		species.number = spec[1]
		for _form in 3:
			species.forms.append(WgSpeciesForm.new())
		_world.species.register(species)
	_world.sandbox.write_json("config/pokedex.json", {"dexes": ["regional"]})
	_world.pokedex.register(_dex(&"regional", [&"rattata"]))
	_world.pokedex.register(_dex(&"tower_dex", [&"latias", &"latios"]))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _dex(id: StringName, species: Array) -> WgDex:
	var dex := WgDex.new()
	dex.id = id
	dex.start = 0
	for entry: StringName in species:
		dex.creatures.append({"species": entry, "form": 0})
	return dex


func _answers(asked: Dictionary) -> Dictionary:
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	return found


func test_the_pokedex_on_and_off_by_switch_100() -> void:
	assert_bool(_world.holds("pokedex.enabled()", null)).is_false()
	await _world.run_script("pokedex.enable()")
	assert_bool(_world.story.has(&"switch_100")).is_true()
	assert_bool(_world.holds("pokedex.enabled()", null)).is_true()
	await _world.run_script("pokedex.disable()")
	assert_bool(_world.story.has(&"switch_100")).is_false()


func test_national_opens_every_species_and_shows_the_national_one_off_takes_it_back() -> void:
	var unlocked := {
		'pokedex.creature_unlocked(&"rattata")': true,
		'pokedex.creature_unlocked(&"latias")': false,
		"pokedex.national": false,
	}
	assert_dict(_answers(unlocked)).is_equal(unlocked)
	await _world.run_script("pokedex.national = true")
	assert_array([_world.story.has(&"switch_99"), _world.pokedex.dex]).is_equal([true, &"national"])
	assert_array(_world.pokedex.dexes).is_equal([&"regional", &"national"])
	assert_bool(_world.holds('pokedex.creature_unlocked(&"latias")', null)).is_true()
	await _world.run_script("pokedex.national = false")
	assert_array([_world.story.has(&"switch_99"), _world.pokedex.dex]).is_equal(
		[false, &"regional"]
	)
	assert_array(_world.pokedex.dexes).is_equal([&"regional"])
	# The national one shown opens every species, the switch off.
	_world.pokedex.add_dex(&"national")
	_world.pokedex.dex = &"national"
	assert_bool(_world.holds('pokedex.creature_unlocked(&"latias")', null)).is_true()


func test_a_species_marked_caught_when_open_taken_back_by_form_or_whole() -> void:
	# Out of the Pokédex shown: nothing; the Pokédex off changes nothing.
	await _world.run_script(
		'pokedex.mark_captured(&"latias")\npokedex.mark_captured(&"rattata", 2)'
	)
	(
		assert_array([_world.pokedex.is_caught(&"latias"), _world.pokedex.forms_caught(&"rattata")])
		. is_equal([false, [2]])
	)
	await _world.run_script('pokedex.mark_seen(&"rattata", 0, true)')
	var asked := {
		'pokedex.has_seen(&"rattata") and pokedex.has_seen(&"rattata", 2)': true,
		'pokedex.has_seen(&"rattata", 1)': false,
		'pokedex.has_captured(&"rattata", 2) and not pokedex.has_captured(&"rattata", 0)': true,
		'pokedex.form_seen(&"rattata") == 5 and pokedex.get_forms(&"rattata") == 5': true,
		'pokedex.form_caught(&"rattata") == 4': true,
		'pokedex.form_seen(&"latias") == 0': true,
		"pokedex.pokemon_seen() == 1 and pokedex.pokemon_captured() == 1": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	await _world.run_script('pokedex.unmark_captured(&"rattata", 2)')
	(
		assert_array(
			[_world.pokedex.forms_seen(&"rattata"), _world.pokedex.forms_caught(&"rattata")]
		)
		. is_equal([[0, 2], []])
	)
	await _world.run_script(
		'pokedex.mark_captured(&"rattata", 2)\npokedex.unmark_captured(&"rattata")'
	)
	assert_bool(_world.pokedex.is_caught(&"rattata")).is_false()
	await _world.run_script('pokedex.unmark_seen(&"rattata", 0)')
	assert_array(_world.pokedex.forms_seen(&"rattata")).is_equal([2])
	await _world.run_script('pokedex.unmark_seen(&"rattata")')
	assert_bool(_world.pokedex.is_seen(&"rattata")).is_false()


func test_the_species_defeated_and_caught_counted_while_the_pokedex_is_on() -> void:
	var counted := (
		'pokedex.increase_creature_fought(&"rattata")\npokedex.set_creature_fought(&"latias", 4)'
		+ '\npokedex.increase_creature_caught_count(&"rattata")'
	)
	await _world.run_script(counted)
	(
		assert_array([_world.pokedex.defeated(&"rattata"), _world.pokedex.defeated(&"latias")])
		. is_equal([0, 0])
	)
	assert_int(_world.pokedex.times_caught(&"rattata")).is_equal(0)
	_world.story.set_flag(&"switch_100")
	await _world.run_script(
		(
			'pokedex.increase_creature_fought(&"rattata")\npokedex.pokemon_fought_inc(&"rattata")'
			+ '\npokedex.set_creature_fought(&"latias", 4)'
			+ '\npokedex.increase_creature_caught_count(&"rattata")'
			+ '\npokedex.pokemon_captured_inc(&"rattata")'
		)
	)
	var asked := {
		'pokedex.creature_fought(&"rattata") == 2': true,
		'pokedex.creature_fought(&"latias") == 4': true,
		'pokedex.creature_caught_count(&"rattata") == 2': true,
	}
	assert_dict(_answers(asked)).is_equal(asked)


func test_the_species_of_a_pokedex_seen_and_caught_counted() -> void:
	_world.pokedex.catch(&"rattata")
	_world.pokedex.see(&"latias")
	_world.pokedex.catch(&"latios")
	var asked := {
		"pokedex.variant_creature_seen() == 1": true,
		"pokedex.variant_creature_caught() == 1": true,
		'pokedex.variant_creature_seen(&"tower_dex") == 2': true,
		'pokedex.variant_creature_caught(&"tower_dex") == 1': true,
		'pokedex.variant_creature_seen(&"nowhere") == 0': true,
		# Latios, out of the Pokédex shown, counted in every one.
		"pokedex.pokemon_captured() == 2": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
