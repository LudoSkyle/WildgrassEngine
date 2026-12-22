extends GdUnitTestSuite

# The forms a Pokémon is made in when none is given (the bilan's batch 5):
# Burmy's cloak by the place, Deerling's and Sawsbuck's season by the date.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")
const PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	_world.pokemon.reset()
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_species(&"burmy", 3)
	_species(&"deerling", 4)
	_species(&"sawsbuck", 4)


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func _species(id: StringName, forms: int) -> void:
	var species := WgSpecies.new()
	species.id = id
	species.name = String(id).capitalize()
	for number in forms:
		var form := WgSpeciesForm.new()
		form.form = number
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 50
		form.growth_rate = WgExperience.Growth.NORMAL
		form.female_rate = -1.0
		form.abilities.assign([&"shed_skin"])
		species.forms.append(form)
	_world.species.register(species)


func test_burmy_s_cloak_is_trash_on_bare_ground_inside_plant_in_grass_sandy_else() -> void:
	var cases := [
		[{"place": &"grass", "outside": true}, PokemonMaker.BURMY_PLANT],
		[{"place": &"grass", "outside": false}, PokemonMaker.BURMY_PLANT],
		[{"place": &"", "outside": false}, PokemonMaker.BURMY_TRASH],
		[{"place": &"", "outside": true}, PokemonMaker.BURMY_SANDY],
		[{"place": &"cave", "outside": false}, PokemonMaker.BURMY_SANDY],
		[{"place": &"sand", "outside": true}, PokemonMaker.BURMY_SANDY],
		[{}, PokemonMaker.BURMY_SANDY],
	]
	for case: Array in cases:
		var at: Dictionary = case[0]
		assert_int(PokemonMaker.burmy_form(at)).override_failure_message(str(at)).is_equal(case[1])


func test_deerling_s_season_turns_on_the_21st_of_march_june_september_and_december() -> void:
	var cases := [
		[1, 5, 3],
		[2, 28, 3],
		[3, 20, 3],
		[3, 21, 0],
		[4, 1, 0],
		[5, 31, 0],
		[6, 20, 0],
		[6, 21, 1],
		[7, 1, 1],
		[8, 31, 1],
		[9, 20, 1],
		[9, 21, 2],
		[10, 1, 2],
		[11, 30, 2],
		[12, 20, 2],
		[12, 21, 3],
		[13, 5, 0],
	]
	for case: Array in cases:
		var today := {"month": case[0], "day": case[1]}
		var found := PokemonMaker.season_form(today)
		assert_int(found).override_failure_message(str(today)).is_equal(case[2])


func test_a_burmy_made_takes_the_cloak_of_where_the_player_stands() -> void:
	var map := _world.map({Vector2i(1, 1): T.GRASS, Vector2i(2, 1): T.POND})
	map.outside = false
	# No player yet: nowhere known, Sandy.
	assert_dict(_world.services.encounters.player_place()).is_empty()
	assert_int(_world.pokemon.make(&"burmy", 5).form).is_equal(PokemonMaker.BURMY_SANDY)
	var player := _world.walker(Vector2i(1, 1))
	_world.maps.traveller = player
	assert_dict(_world.services.encounters.player_place()).is_equal(
		{"place": &"grass", "outside": false}
	)
	assert_int(_world.pokemon.make(&"burmy", 5).form).is_equal(PokemonMaker.BURMY_PLANT)
	player.place_at(Vector2i(3, 1))
	assert_int(_world.pokemon.make(&"burmy", 5).form).is_equal(PokemonMaker.BURMY_TRASH)
	map.outside = true
	assert_int(_world.pokemon.make(&"burmy", 5).form).is_equal(PokemonMaker.BURMY_SANDY)
	player.place_at(Vector2i(2, 1))
	assert_int(_world.pokemon.make(&"burmy", 5).form).is_equal(PokemonMaker.BURMY_SANDY)
	# A form given is kept; a group's -1 is left for the rule.
	assert_int(_world.pokemon.make(&"burmy", 5, {"form": 1}).form).is_equal(1)
	player.place_at(Vector2i(1, 1))
	assert_int(_world.pokemon.make(&"burmy", 5, {"form": 2}).form).is_equal(2)
	assert_int(_world.pokemon.group_form(&"burmy", -1)).is_equal(-1)


func test_deerling_and_sawsbuck_made_take_the_season_of_the_date() -> void:
	_world.pokemon.date = func() -> Dictionary: return {"month": 7, "day": 2}
	assert_int(_world.pokemon.make(&"deerling", 5).form).is_equal(1)
	_world.pokemon.date = func() -> Dictionary: return {"month": 10, "day": 2}
	assert_int(_world.pokemon.make(&"sawsbuck", 40).form).is_equal(2)
	assert_int(_world.pokemon.make(&"deerling", 5, {"form": 3}).form).is_equal(3)
	# By default, the player's calendar.
	var maker := PokemonMaker.new(
		_world.logger,
		_world.config,
		_world.species,
		_world.natures,
		_world.moves,
		_world.bag,
		_world.trainer,
		_world.zones
	)
	var today := Time.get_date_dict_from_system()
	var found: Dictionary = maker.date.call()
	assert_array([found.get("month"), found.get("day")]).is_equal([today["month"], today["day"]])
	assert_int(maker.make(&"deerling", 5).form).is_equal(PokemonMaker.season_form(today))


func test_a_game_loaded_gives_deerling_and_sawsbuck_today_s_season() -> void:
	_world.pokemon.date = func() -> Dictionary: return {"month": 7, "day": 2}
	var mine := _world.pokemon.make(&"deerling", 5)
	var roaming := _world.pokemon.make(&"sawsbuck", 40)
	var burmy := _world.pokemon.make(&"burmy", 5, {"form": 2})
	_world.party.add(mine)
	_world.party.add(burmy)
	_world.boxes.store(_world.pokemon.make(&"sawsbuck", 40))
	_world.services.encounters.roaming.add(roaming, [&"field"])
	var boxes := _world.boxes.state()
	_world.pokemon.date = func() -> Dictionary: return {"month": 10, "day": 2}
	_world.boxes.restore(boxes)
	assert_int(mine.form).is_equal(1)
	_world.save.loaded.emit(1)
	assert_array([mine.form, roaming.form, burmy.form]).is_equal([2, 2, 2])
	assert_int(_world.boxes.at(0, 0).form).is_equal(2)


func test_in_a_studio_project_the_season_is_the_game_s_calendar_s_or_the_player_s_clock_s() -> void:
	_studio = StudioProject.install(_world)
	_world.story.set_value(&"variable_15", 7)
	_world.story.set_value(&"variable_16", 2)
	assert_dict(_world.pokemon.date.call()).is_equal({"month": 7, "day": 2})
	assert_int(_world.pokemon.make(&"deerling", 5).form).is_equal(1)
	# Its 13th month, Spring.
	_world.story.set_value(&"variable_15", 13)
	assert_int(_world.pokemon.make(&"deerling", 5).form).is_equal(0)
	_world.story.set_flag(&"switch_7")
	_world.story.set_value(&"variable_15", 13)
	var today := Time.get_date_dict_from_system()
	var found: Dictionary = _world.pokemon.date.call()
	assert_array([found["month"], found["day"]]).is_equal([today["month"], today["day"]])
