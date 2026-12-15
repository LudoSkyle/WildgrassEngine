extends GdUnitTestSuite

# The party (feature 23): Pokémon made by the tests' maker, added, moved,
# kept by the save through JSON as a save file holds it.

const World := preload("res://tests/support/walking_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.trainer.reset()
	_world.pokemon.reset()
	for id: StringName in [&"pichu", &"eevee", &"ralts"]:
		var species := WgSpecies.new()
		species.id = id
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
		form.abilities.assign([&"static", &"run_away", &"lightning_rod"])
		form.female_rate = 50.0
		species.forms.append(form)
		var second := WgSpeciesForm.new()
		second.form = 1
		second.base_stats.assign(form.base_stats)
		second.abilities.assign([&"plus", &"minus", &"telepathy"])
		species.forms.append(second)
		_world.species.register(species)
	var move := WgMove.new()
	move.id = &"tackle"
	move.pp = 35
	_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _made(species: StringName, level := 10, options := {}) -> WgPokemon:
	return _world.pokemon.make(species, level, options)


func _logged(text: String) -> Array:
	return _world.logged.filter(func(line: String) -> bool: return line.contains(text))


func test_added_bound_and_recorded_by_the_pokedex_an_egg_not() -> void:
	var written := WgPokemon.new()
	written.species = &"eevee"
	written.form = 1
	written.level = 5
	assert_bool(_world.party.add(written)).is_true()
	assert_object(written.maker).is_same(_world.pokemon)
	assert_bool(_world.pokedex.is_caught(&"eevee", 1)).is_true()
	assert_bool(_world.pokedex.is_seen(&"eevee", 1)).is_true()
	var egg := _made(&"ralts", 1, {})
	egg.steps_left = 2560
	assert_bool(_world.party.add(egg)).is_true()
	assert_bool(_world.pokedex.is_seen(&"ralts")).is_false()
	assert_bool(_world.party.add(written)).is_false()
	assert_int(_world.party.size()).is_equal(2)


func test_full_at_the_config_s_size_the_next_refused_and_logged() -> void:
	assert_int(WgPartyConfig.new().size).is_equal(6)
	_world.sandbox.write_json("config/party.json", {"size": 2})
	assert_bool(_world.party.add(_made(&"pichu"))).is_true()
	assert_bool(_world.party.is_full()).is_false()
	assert_bool(_world.party.add(_made(&"eevee"))).is_true()
	assert_bool(_world.party.is_full()).is_true()
	assert_bool(_world.party.add(_made(&"ralts"))).is_false()
	assert_bool(_world.pokedex.is_seen(&"ralts")).is_false()
	assert_array(_logged("ralts not added: the party is full")).has_size(1)


func test_removed_swapped_and_read_in_order_each_change_told() -> void:
	var told := [0]
	_world.party.changed.connect(func() -> void: told[0] += 1)
	for species: StringName in [&"pichu", &"eevee", &"ralts"]:
		_world.party.add(_made(species))
	assert_bool(_world.party.swap(0, 2)).is_true()
	assert_bool(_world.party.swap(0, 3)).is_false()
	(
		assert_array(
			_world.party.all().map(func(pokemon: WgPokemon) -> StringName: return pokemon.species)
		)
		. is_equal([&"ralts", &"eevee", &"pichu"])
	)
	assert_that(_world.party.remove(1).species).is_equal(&"eevee")
	assert_object(_world.party.remove(5)).is_null()
	assert_object(_world.party.remove(2)).is_null()
	assert_object(_world.party.remove(-1)).is_null()
	assert_that(_world.party.at(1).species).is_equal(&"pichu")
	assert_object(_world.party.at(2)).is_null()
	assert_object(_world.party.at(-1)).is_null()
	assert_int(told[0]).is_equal(5)
	_world.party.all().clear()
	assert_int(_world.party.size()).is_equal(2)


func test_put_back_from_a_box_in_place_of_one_or_after_the_last_not_obtained_again() -> void:
	var objective := WgQuestObjective.new()
	objective.kind = &"obtain_egg"
	objective.amount = 9
	var quest := WgQuest.new()
	quest.id = &"eggs"
	quest.objectives = [objective]
	_world.quests.register(quest)
	_world.quests.start(&"eggs")
	var told := [0]
	_world.party.changed.connect(func() -> void: told[0] += 1)
	var pichu := _made(&"pichu")
	_world.party.add(pichu)
	var egg := _made(&"ralts", 1)
	egg.steps_left = 10
	egg.maker = null
	assert_bool(_world.party.put(1, egg)).is_true()
	assert_object(egg.maker).is_not_null()
	var eevee := _made(&"eevee")
	assert_bool(_world.party.put(0, eevee)).is_true()
	assert_array(_world.party.all()).is_equal([eevee, egg])
	assert_int(_world.quests.progress(&"eggs", 0)).is_equal(0)
	assert_bool(_world.pokedex.is_caught(&"eevee")).is_false()
	assert_int(told[0]).is_equal(3)
	for refused: Array in [[3, pichu], [-1, pichu], [0, egg], [2, null]]:
		assert_bool(_world.party.put(refused[0], refused[1])).is_false()
	for species: StringName in [&"pichu", &"pichu", &"pichu", &"pichu"]:
		_world.party.add(_made(species))
	assert_bool(_world.party.put(6, pichu)).is_false()
	assert_int(_world.party.size()).is_equal(6)
	assert_int(told[0]).is_equal(7)


func test_found_by_species_alive_counted_among_the_first_healed() -> void:
	for species: StringName in [&"pichu", &"eevee", &"ralts", &"eevee"]:
		_world.party.add(_made(species))
	assert_bool(_world.party.has(&"eevee")).is_true()
	assert_bool(_world.party.has(&"mew")).is_false()
	assert_int(_world.party.index_of(&"eevee")).is_equal(1)
	assert_int(_world.party.index_of(&"mew")).is_equal(-1)
	_world.party.at(0).set_hp(0)
	_world.party.at(1).steps_left = 10
	assert_int(_world.party.alive_count()).is_equal(2)
	assert_int(_world.party.alive_count(2)).is_equal(0)
	assert_int(_world.party.alive_count(3)).is_equal(1)
	assert_int(_world.party.alive_count(9)).is_equal(2)
	assert_that(_world.party.first_alive().species).is_equal(&"ralts")
	_world.party.at(2).set_hp(0)
	_world.party.at(3).set_hp(0)
	assert_object(_world.party.first_alive()).is_null()
	_world.party.heal()
	assert_int(_world.party.alive_count()).is_equal(3)
	assert_int(_world.party.at(0).hp).is_equal(_world.party.at(0).max_hp())


func test_kept_by_the_save_through_json_and_not_told_to_the_pokedex_again() -> void:
	var pichu := _made(
		&"pichu",
		12,
		{
			"nickname": "Zap",
			"held_item": "oran_berry",
			"ivs": {"attack": 7},
			"evs": {"hp": 252},
			"moves": ["tackle"]
		}
	)
	pichu.code = 0xFFFFFFFE
	pichu.status = &"burn"
	pichu.moves[0].pp = 3
	pichu.ribbons.append(&"champion")
	pichu.title_ribbon = &"champion"
	pichu.conditions[&"cool"] = 9
	_world.party.add(pichu)
	_world.party.add(_made(&"eevee"))
	var saved: Variant = JSON.parse_string(JSON.stringify(_world.party.state()))
	_world.pokedex.reset()
	_world.party.reset()
	assert_bool(_world.party.is_empty()).is_true()
	_world.party.restore(saved)
	assert_bool(_world.pokedex.is_seen(&"pichu")).is_false()
	var back := _world.party.at(0)
	assert_int(_world.party.size()).is_equal(2)
	assert_object(back.maker).is_same(_world.pokemon)
	assert_dict(back.to_data()).is_equal(pichu.to_data())
	assert_int(back.code).is_equal(0xFFFFFFFE)
	assert_that(back.status).is_equal(&"burn")
	assert_that(typeof(back.ivs.keys()[0])).is_equal(TYPE_STRING_NAME)
	assert_that(typeof(back.ivs[&"attack"])).is_equal(TYPE_INT)
	assert_int(back.ivs[&"attack"]).is_equal(7)
	assert_int(back.moves[0].pp).is_equal(3)
	assert_int(back.moves[0].max_pp).is_equal(35)
	assert_that(back.ribbons[0]).is_equal(&"champion")
	assert_that(back.title_ribbon).is_equal(&"champion")
	assert_int(back.stat(&"attack")).is_equal(pichu.stat(&"attack"))


func test_a_saved_pokemon_of_a_species_gone_is_kept_and_logged() -> void:
	_world.party.restore({"pokemon": [{"species": "missingno", "level": 3}, "not a pokemon"]})
	assert_int(_world.party.size()).is_equal(1)
	assert_int(_world.party.at(0).level).is_equal(3)
	assert_array(_logged("species 'missingno' is not in the game")).has_size(1)


func test_a_game_s_card_shows_each_pokemon_s_icon_from_the_summary() -> void:
	var pichu := _made(&"pichu", 10, {"shiny": true, "gender": WgPokemon.Gender.FEMALE, "form": 1})
	pichu.hp = pichu.max_hp() / 2
	pichu.status = &"burn"
	var egg := _made(&"ralts", 1, {"shiny": false, "gender": WgPokemon.Gender.MALE})
	egg.steps_left = 2560
	var fainted := _made(&"eevee", 10, {"shiny": false, "gender": WgPokemon.Gender.MALE})
	fainted.hp = 0
	for pokemon: WgPokemon in [pichu, egg, fainted]:
		_world.party.add(pokemon)
	var party: Array = _world.save.summary_now()["party"]
	(
		assert_that(party)
		. is_equal(
			[
				{
					"species": "pichu",
					"form": 1,
					"shiny": true,
					"female": true,
					"egg": false,
					"status": "burn",
					"hp_rate": float(pichu.max_hp() / 2) / pichu.max_hp(),
				},
				{
					"species": "ralts",
					"form": 0,
					"shiny": false,
					"female": false,
					"egg": true,
					"status": "",
					"hp_rate": 1.0,
				},
				{
					"species": "eevee",
					"form": 0,
					"shiny": false,
					"female": false,
					"egg": false,
					"status": "",
					"hp_rate": 0.0,
				},
			]
		)
	)
	_world.party.remove(0)
	_world.party.remove(0)
	_world.party.remove(0)
	assert_that(_world.save.summary_now()["party"]).is_equal([])


func test_a_text_s_party_placeholder_is_a_pokemon_s_name_empty_without_one() -> void:
	var named := _made(&"pichu")
	named.nickname = "Zap"
	var plain := _made(&"eevee")
	plain.species_data().name = "Eevee"
	_world.party.add(named)
	_world.party.add(plain)
	(
		assert_str(
			_world.texts.format("{party:1}, {party:2}; [{party:3}] [{party:0}] [{party:1x}]")
		)
		. is_equal("Zap, Eevee; [] [] []")
	)
	assert_array(_world.logged).is_empty()


func test_each_pokemon_taken_in_counts_its_species_caught_an_egg_not() -> void:
	_world.party.add(_made(&"eevee"))
	_world.party.add(_made(&"eevee"))
	var egg := _made(&"ralts")
	egg.steps_left = 10
	_world.party.add(egg)
	(
		assert_array([_world.pokedex.times_caught(&"eevee"), _world.pokedex.times_caught(&"ralts")])
		. is_equal([2, 0])
	)
