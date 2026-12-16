extends GdUnitTestSuite

# Studio's words for the day care (`$daycare`) and the party's
# `add_pokemon` and `remove_pokemon`, as the Sample's day care scripts say
# them: a Pokémon left, its price and name, taken back, an egg and its
# chance, and a day care the game no longer has.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioDaycare := preload("res://addons/wildgrass/studio/studio_daycare.gd")
const _StudioParty := preload("res://addons/wildgrass/studio/studio_party.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"mama", &"babymon"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		var form := WgSpeciesForm.new()
		form.female_rate = 50.0
		form.egg_groups.assign([1])
		form.baby = &"babymon"
		form.hatch_steps = 20
		form.abilities.assign([&"one"])
		species.forms.append(form)
		_world.species.register(species)
	var move := WgMove.new()
	move.id = &"tackle"
	move.pp = 35
	_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.pokemon.reset()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A Mama of `gender` at level 10, in the party.
func _mama(gender: WgPokemon.Gender, nickname := "") -> WgPokemon:
	var made := _world.pokemon.make(&"mama", 10, {"gender": gender, "trainer_id": 1})
	made.nickname = nickname
	_world.party.add(made)
	return made


func _daycare() -> WgDaycareService:
	return _world.services.daycare


func test_a_pokemon_of_the_party_is_left_named_priced_then_taken_out() -> void:
	var mother := _mama(WgPokemon.Gender.FEMALE, "Ma")
	await _world.run_script(
		(
			"set_gs(1, daycare.empty(0))\n"
			+ "set_gs(2, daycare.store(0, actors.at(0)))\n"
			+ "pokemon_party.remove_pokemon(0)\n"
			+ "set_gs(3, daycare.empty(0))\n"
			+ "set_gs(4, daycare.full(0))\n"
			+ "set_gv(5, daycare.price(0, 0))\n"
			+ 'set_gv(6, daycare.get_pokemon(0, 0, &"name"))\n'
			+ 'set_gv(7, daycare.get_pokemon(0, 0, &"given_name"))\n'
			+ 'set_gs(8, daycare.get_pokemon(0, 1, &"name") == null)\n'
			+ "set_gs(9, daycare.store(0, null))"
		)
	)
	var switches: Array = []
	for at: int in [1, 2, 3, 4, 8, 9]:
		switches.append(_world.story.has(StringName("switch_%d" % at)))
	assert_array(switches).is_equal([true, true, false, false, true, false])
	assert_int(_world.party.size()).is_equal(0)
	assert_object(_daycare().pokemon_at(0, 0)).is_same(mother)
	assert_int(_world.story.value(&"variable_5")).is_equal(100)
	assert_str(_world.story.value(&"variable_6")).is_equal("Mama")
	assert_str(_world.story.value(&"variable_7")).is_equal("Ma")
	await _world.run_script("set_gs(10, daycare.store(0, actors.at(0)))")
	assert_bool(_world.story.has(&"switch_10")).is_false()


func test_two_left_fill_it_each_word_takes_one_back_to_the_party() -> void:
	var mother := _mama(WgPokemon.Gender.FEMALE)
	var father := _mama(WgPokemon.Gender.MALE)
	_daycare().store(0, mother)
	_daycare().store(0, father)
	_world.party.remove(0)
	_world.party.remove(0)
	await _world.run_script(
		(
			"set_gs(1, daycare.full(0))\n"
			+ "set_gs(2, pokemon_party.add_pokemon(daycare.retreive_pokemon(0, 1)))\n"
			+ "set_gs(3, daycare.retrieve_pokemon(0, 1) == null)\n"
			+ "set_gs(4, daycare.full(0))"
		)
	)
	(
		assert_array(
			[1, 2, 3, 4].map(
				func(at: int) -> bool: return _world.story.has(StringName("switch_%d" % at))
			)
		)
		. is_equal([true, true, true, false])
	)
	assert_object(_world.party.at(0)).is_same(father)
	await _world.run_script("pokemon_party.add_pokemon(daycare.withdraw_pokemon(0, 0))")
	assert_object(_world.party.at(1)).is_same(mother)
	assert_bool(_daycare().is_empty(0)).is_true()


func test_a_full_party_sends_it_to_a_box_its_number_given() -> void:
	_world.sandbox.write_json("config/party.json", {"size": 1})
	_mama(WgPokemon.Gender.FEMALE)
	var left := _world.pokemon.make(&"mama", 10)
	_daycare().store(0, left)
	await _world.run_script(
		(
			"var boxed = pokemon_party.add_pokemon(daycare.retreive_pokemon(0, 0))\n"
			+ "set_gv(1, typeof(boxed))\n"
			+ "set_gv(2, boxed)\n"
			+ "var none = pokemon_party.add_pokemon(null)\n"
			+ "set_gs(3, typeof(none) == TYPE_BOOL and not none)\n"
			+ "var other = pokemon_party.add_pokemon(42)\n"
			+ "set_gs(4, typeof(other) == TYPE_BOOL and not other)"
		)
	)
	assert_int(_world.story.value(&"variable_1")).is_equal(TYPE_INT)
	assert_int(_world.story.value(&"variable_2")).is_equal(0)
	assert_object(_world.boxes.at(0, 0)).is_same(left)
	assert_array([_world.story.has(&"switch_3"), _world.story.has(&"switch_4")]).is_equal(
		[true, true]
	)


func test_an_egg_laid_is_told_its_chance_too_then_taken() -> void:
	var mother := _mama(WgPokemon.Gender.FEMALE)
	var father := _mama(WgPokemon.Gender.MALE)
	await _world.run_script(
		(
			"set_gv(1, daycare.retreive_egg_rate(0))\n"
			+ "set_gs(2, daycare.has_egg(0))\n"
			+ "set_gs(3, daycare.retreive_egg(0) == null)"
		)
	)
	assert_int(_world.story.value(&"variable_1")).is_equal(0)
	assert_array([_world.story.has(&"switch_2"), _world.story.has(&"switch_3")]).is_equal(
		[false, true]
	)
	var daycare := _daycare()
	daycare.store(0, mother)
	daycare.store(0, father)
	daycare._daycares[0]["rate"] = 100
	daycare.steps = WgDaycareService.STEPS_PER_TRY - 1
	daycare.step(true)
	await _world.run_script(
		(
			"set_gv(4, daycare.retrieve_egg_rate(0))\n"
			+ "set_gs(5, daycare.layed_egg(0))\n"
			+ "set_gs(6, daycare.has_egg(0))\n"
			+ "var egg = daycare.retrieve_egg(0)\n"
			+ "set_gs(7, egg.egg())\n"
			+ "set_gs(8, daycare.has_egg(0))\n"
			+ "pokemon_party.add_pokemon(egg)"
		)
	)
	assert_int(_world.story.value(&"variable_4")).is_equal(100)
	(
		assert_array(
			[5, 6, 7, 8].map(
				func(at: int) -> bool: return _world.story.has(StringName("switch_%d" % at))
			)
		)
		. is_equal([true, true, true, false])
	)
	assert_bool(_world.party.at(2).is_egg()).is_true()
	assert_str(String(_world.party.at(2).species)).is_equal("babymon")


func test_a_day_care_the_game_no_longer_has_holds_nothing_and_takes_nothing() -> void:
	var service := WgDaycareService.new(null, _world.pokemon, _world.bag)
	var words := _StudioDaycare.new(service, _world.texts)
	service.store(0, _mama(WgPokemon.Gender.FEMALE))
	assert_bool(words.empty(0)).is_false()
	service = null
	var given := _world.party.at(0)
	assert_bool(words.store(0, given)).is_false()
	assert_object(words.retrieve_pokemon(0, 0)).is_null()
	assert_int(words.price(0, 0)).is_equal(0)
	assert_object(words.get_pokemon(0, 0, &"name")).is_null()
	assert_array([words.full(0), words.empty(0), words.has_egg(0)]).is_equal([false, true, false])
	assert_object(words.retrieve_egg(0)).is_null()
	assert_int(words.retrieve_egg_rate(0)).is_equal(0)
	# Nor a party the game no longer has.
	var party := WgPartyService.new(null, null, _world.pokemon, null)
	var party_words := _StudioParty.new(party, null)
	party = null
	assert_bool(party_words.add_pokemon(given)).is_false()
	party_words.remove_pokemon(0)
