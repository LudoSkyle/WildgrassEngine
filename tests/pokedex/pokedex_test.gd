extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _events: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_events = []
	for spec: Array in [
		[&"bulbasaur", 1], [&"ivysaur", 2], [&"pikachu", 25], [&"rattata", 19], [&"mew", 151]
	]:
		var species := WgSpecies.new()
		species.id = spec[0]
		species.number = spec[1]
		species.forms.append(WgSpeciesForm.new())
		_world.species.register(species)
	var pokedex := _world.pokedex
	pokedex.seen.connect(
		func(id: StringName, form: int, first: bool) -> void:
			_events.append("seen %s %d %s" % [id, form, first])
	)
	pokedex.caught.connect(
		func(id: StringName, form: int, first: bool) -> void:
			_events.append("caught %s %d %s" % [id, form, first])
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _dex(id: StringName, species: Array, start := 1) -> WgDex:
	var dex := WgDex.new()
	dex.id = id
	dex.start = start
	for entry: Variant in species:
		dex.creatures.append({"species": entry, "form": 0} if entry is StringName else entry)
	return dex


func test_seeing_and_catching_keep_each_form_and_tell_the_first_time() -> void:
	var pokedex := _world.pokedex
	assert_bool(pokedex.see(&"rattata", 1)).is_true()
	assert_bool(pokedex.see(&"rattata", 1)).is_false()
	assert_bool(pokedex.catch(&"rattata")).is_true()
	assert_bool(pokedex.catch(&"rattata")).is_false()
	assert_array(_events).is_equal(
		[
			"seen rattata 1 true",
			"seen rattata 1 false",
			"seen rattata 0 true",
			"caught rattata 0 true",
			"seen rattata 0 false",
			"caught rattata 0 false"
		]
	)
	assert_array(pokedex.forms_seen(&"rattata")).is_equal([0, 1])
	assert_array(pokedex.forms_caught(&"rattata")).is_equal([0])
	assert_bool(pokedex.is_seen(&"rattata")).is_true()
	assert_bool(pokedex.is_caught(&"rattata", 1)).is_false()
	assert_bool(pokedex.is_caught(&"rattata")).is_true()
	assert_bool(pokedex.is_seen(&"mew")).is_false()
	pokedex.forget(&"rattata")
	assert_bool(pokedex.is_seen(&"rattata")).is_false()
	assert_bool(pokedex.is_caught(&"rattata")).is_false()


func test_an_unknown_species_is_refused() -> void:
	assert_bool(_world.pokedex.see(&"missingno")).is_false()
	assert_bool(_world.pokedex.catch(&"missingno")).is_false()
	assert_bool(_world.pokedex.is_seen(&"missingno")).is_false()
	assert_array(_events).is_empty()
	assert_array(_world.logged).is_equal(["ERROR unknown species 'missingno'"])


func test_a_pokedex_numbers_its_species_from_its_start_and_skips_unknown_ones() -> void:
	_world.pokedex.register(
		_dex(&"kanto", [&"pikachu", &"glitch", {"species": &"rattata", "form": 1}], 10)
	)
	var kanto := _world.pokedex.find(&"kanto")
	assert_int(kanto.number_of(&"rattata")).is_equal(12)
	assert_int(kanto.number_of(&"mew")).is_equal(0)
	assert_int(_dex(&"johto", [&"mew"], 7).number_of(&"mew")).is_equal(7)
	assert_array(_world.pokedex.entries(&"kanto")).is_equal(
		[
			{"species": &"pikachu", "form": 0, "number": 10},
			{"species": &"rattata", "form": 1, "number": 12}
		]
	)
	_world.pokedex.entries(&"kanto")
	assert_array(_world.logged).is_equal(["WARN Pokédex 'kanto' lists an unknown species 'glitch'"])


func test_registered_then_the_folder_s_then_a_source_s_the_game_s_win_an_unknown_one_logged(
) -> void:
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "dex")
	ResourceSaver.save(_dex(&"johto", [&"mew"]), _world.sandbox.root + "dex/johto.tres")
	_world.pokedex.register(_dex(&"kanto", [&"pikachu"]))
	# The source also answers the game's own ids: the game's win.
	_world.pokedex.add_source(
		func(id: StringName) -> WgDex:
			return _dex(&"", [&"bulbasaur"]) if id in [&"hoenn", &"johto", &"kanto"] else null
	)
	var species := func(id: StringName) -> Array:
		return _world.pokedex.entries(id).map(
			func(entry: Dictionary) -> StringName: return entry["species"]
		)
	assert_array([species.call(&"johto"), species.call(&"kanto")]).is_equal(
		[[&"mew"], [&"pikachu"]]
	)
	assert_str(_world.pokedex.find(&"hoenn").id).is_equal("hoenn")
	assert_object(_world.pokedex.find(&"sinnoh")).is_null()
	assert_array(_world.logged).is_equal(["ERROR unknown Pokédex 'sinnoh'"])


func test_the_national_one_is_every_species_by_national_number_unless_the_game_has_its_own(
) -> void:
	var numbers: Array[String] = []
	for entry in _world.pokedex.entries(&"national"):
		numbers.append("%d %s" % [entry["number"], entry["species"]])
	assert_array(numbers).is_equal(
		["1 bulbasaur", "2 ivysaur", "19 rattata", "25 pikachu", "151 mew"]
	)
	assert_array(_world.logged).is_empty()
	_world.pokedex.register(_dex(&"national", [&"mew"]))
	(
		assert_array(
			_world.pokedex.entries(&"national").map(
				func(entry: Dictionary) -> StringName: return entry["species"]
			)
		)
		. is_equal([&"mew"])
	)


func test_a_species_number_is_the_pokedex_s_the_national_one_by_national_number() -> void:
	_world.pokedex.register(_dex(&"kanto", [&"ivysaur", &"pikachu"], 4))
	(
		assert_array(
			[
				_world.pokedex.number_of(&"pikachu", &"kanto"),
				_world.pokedex.number_of(&"mew", &"kanto")
			]
		)
		. is_equal([5, 0])
	)
	(
		assert_array(
			[
				_world.pokedex.number_of(&"pikachu", &"national"),
				_world.pokedex.number_of(&"mew", &"national")
			]
		)
		. is_equal([25, 151])
	)
	assert_int(_world.pokedex.number_of(&"pikachu")).is_equal(
		_world.pokedex.number_of(&"pikachu", _world.pokedex.dex)
	)


func test_counts_are_among_a_pokedex_s_species() -> void:
	_world.pokedex.register(_dex(&"kanto", [&"bulbasaur", &"ivysaur", &"pikachu"]))
	_world.pokedex.see(&"bulbasaur")
	_world.pokedex.catch(&"pikachu")
	_world.pokedex.catch(&"mew")
	assert_int(_world.pokedex.seen_count(&"kanto")).is_equal(2)
	assert_int(_world.pokedex.caught_count(&"kanto")).is_equal(1)
	assert_int(_world.pokedex.seen_count(&"national")).is_equal(3)


func test_the_national_count_reads_no_species_even_without_an_index() -> void:
	# A save's card counts the national Pokédex: no list of every species
	# made for it, none read, though the folder has no index.
	var read: Array[StringName] = []
	_world.species.add_source(
		func(id: StringName) -> WgSpecies:
			read.append(id)
			var made := WgSpecies.new()
			made.number = {&"zubat": 41, &"abra": 63}.get(id, 0)
			made.forms.append(WgSpeciesForm.new())
			return made if id in [&"zubat", &"abra"] else null,
		func() -> Array: return [&"zubat", &"abra"]
	)
	_world.pokedex.see(&"abra")
	_world.pokedex.see(&"bulbasaur")
	read.clear()
	assert_int(_world.pokedex.seen_count(&"national")).is_equal(2)
	assert_array(read).is_empty()


func test_counting_and_ordering_read_no_species_with_the_folder_s_index() -> void:
	# Species of a source, read only when asked for: the national count and
	# its order come from the index, none read.
	var read: Array[StringName] = []
	_world.species.add_source(
		func(id: StringName) -> WgSpecies:
			read.append(id)
			var made := WgSpecies.new()
			made.number = {&"zubat": 41, &"abra": 63}.get(id, 0)
			made.forms.append(WgSpeciesForm.new())
			return made if id in [&"zubat", &"abra"] else null,
		func() -> Array: return [&"zubat", &"abra"]
	)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "pokemon")
	_world.sandbox.set_setting("wildgrass/paths/pokemon", _world.sandbox.root + "pokemon/")
	_world.sandbox.write_json("pokemon/index.json", {"zubat": 41, "abra": 63})
	_world.pokedex.see(&"abra")
	_world.pokedex.see(&"mew")
	read.clear()
	assert_int(_world.pokedex.seen_count(&"national")).is_equal(2)
	var numbers := _world.pokedex.entries(&"national").map(
		func(entry: Dictionary) -> String: return "%d %s" % [entry["number"], entry["species"]]
	)
	assert_array(numbers).is_equal(
		["1 bulbasaur", "2 ivysaur", "19 rattata", "25 pikachu", "41 zubat", "63 abra", "151 mew"]
	)
	assert_array(read).is_empty()


func test_the_player_s_pokedexes_start_from_the_config_and_grow() -> void:
	_world.sandbox.write_json("config/pokedex.json", {"dexes": ["kanto"]})
	_world.pokedex.register(_dex(&"kanto", [&"bulbasaur"]))
	var pokedex := _world.pokedex
	assert_array(pokedex.dexes).is_equal([&"kanto"])
	assert_str(pokedex.dex).is_equal("kanto")
	assert_bool(pokedex.add_dex(&"national")).is_true()
	assert_bool(pokedex.add_dex(&"national")).is_false()
	assert_bool(pokedex.add_dex(&"sinnoh")).is_false()
	assert_array(pokedex.dexes).is_equal([&"kanto", &"national"])
	pokedex.dex = &"national"
	assert_str(pokedex.dex).is_equal("national")
	pokedex.dex = &"elsewhere"
	assert_str(pokedex.dex).is_equal("kanto")


func test_a_pokedex_lists_its_species_numbered_from_0_too() -> void:
	var kanto := _dex(&"kanto", [&"bulbasaur", &"ivysaur"], 0)
	assert_bool(kanto.has(&"bulbasaur")).is_true()
	assert_bool(kanto.has(&"ivysaur")).is_true()
	assert_bool(kanto.has(&"mew")).is_false()
	assert_int(kanto.number_of(&"ivysaur")).is_equal(1)
	assert_int(kanto.number_of(&"mew")).is_equal(0)
	assert_int(_dex(&"johto", [&"mew"], 7).number_of(&"mew")).is_equal(7)


func test_a_pokedex_taken_from_the_player_leaves_the_last_one() -> void:
	_world.sandbox.write_json("config/pokedex.json", {"dexes": ["kanto"]})
	_world.pokedex.register(_dex(&"kanto", [&"bulbasaur"]))
	var pokedex := _world.pokedex
	pokedex.add_dex(&"national")
	pokedex.dex = &"kanto"
	assert_bool(pokedex.remove_dex(&"sinnoh")).is_false()
	assert_bool(pokedex.remove_dex(&"kanto")).is_true()
	assert_array(pokedex.dexes).is_equal([&"national"])
	assert_str(pokedex.dex).is_equal("national")
	assert_bool(pokedex.remove_dex(&"national")).is_false()
	assert_array(pokedex.dexes).is_equal([&"national"])

	pokedex.restore(pokedex.state())
	assert_array(pokedex.dexes).is_equal([&"national"])


func test_an_empty_list_of_pokedexes_is_corrected() -> void:
	_world.sandbox.write_json("config/pokedex.json", {"dexes": []})
	assert_array(_world.pokedex.dexes).is_equal([&"national"])
	assert_array(_world.logged).is_equal(
		["WARN pokedex.json: dexes needs a Pokédex; using national"]
	)


func test_the_screens_keys_keep_the_defaults_unless_given_and_drop_unknown_ones() -> void:
	_world.sandbox.write_json(
		"config/pokedex.json", {"actions": {"list": "", "forms": "test_forms", "zoom": "ui_up"}}
	)
	var config := _world.pokedex.config()
	assert_dict(config.actions).is_equal(
		{"list": "", "forms": "test_forms", "cry": "ui_focus_prev", "habitat": "ui_accept"}
	)
	assert_array(_world.logged).is_equal(["WARN pokedex.json: actions: unknown key 'zoom'"])


func test_a_screen_key_needs_its_input_action_the_missing_one_logged_once() -> void:
	_world.sandbox.write_json(
		"config/pokedex.json", {"actions": {"list": "", "forms": "test_missing"}}
	)
	var event := InputEventAction.new()
	event.action = &"ui_focus_prev"
	event.pressed = true
	var pokedex := _world.pokedex
	assert_bool(pokedex.is_action(event, "cry")).is_true()
	assert_bool(pokedex.is_action(event, "list")).is_false()
	assert_bool(pokedex.is_action(event, "zoom")).is_false()
	event.action = &"test_missing"
	assert_bool(pokedex.is_action(event, "forms")).is_false()
	assert_bool(pokedex.is_action(event, "forms")).is_false()
	assert_array(_world.logged).is_equal(
		["WARN no input action 'test_missing' (pokedex config, actions.forms)"]
	)


func test_saved_and_restored_whole_a_new_game_seeing_nothing() -> void:
	_world.pokedex.register(_dex(&"kanto", [&"bulbasaur", &"rattata"]))
	var pokedex := _world.pokedex
	pokedex.see(&"rattata", 1)
	pokedex.catch(&"rattata")
	pokedex.see(&"mew")
	pokedex.defeat(&"rattata")
	pokedex.defeat(&"rattata")
	pokedex.count_caught(&"rattata")
	pokedex.add_dex(&"kanto")
	pokedex.dex = &"kanto"
	assert_bool(_world.save.write(1)).is_true()
	assert_float(_world.save.summary(1)["pokedex"]).is_equal(1.0)
	var saved: Dictionary = (
		JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))["parts"]["pokedex"]
	)
	assert_that(saved).is_equal(
		{
			"seen": {"rattata": [0.0, 1.0], "mew": [0.0]},
			"caught": {"rattata": [0.0]},
			"defeated": {"rattata": 2.0},
			"times_caught": {"rattata": 1.0},
			"dexes": ["national", "kanto"],
			"dex": "kanto"
		}
	)
	_world.save.new_game(2)
	assert_bool(pokedex.is_seen(&"rattata")).is_false()
	assert_int(pokedex.defeated(&"rattata")).is_equal(0)
	assert_int(pokedex.times_caught(&"rattata")).is_equal(0)
	assert_array(pokedex.dexes).is_equal([&"national"])
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_array(pokedex.forms_seen(&"rattata")).is_equal([0, 1])
	assert_bool(pokedex.is_caught(&"rattata", 0)).is_true()
	assert_bool(pokedex.is_seen(&"mew")).is_true()
	assert_int(pokedex.defeated(&"rattata")).is_equal(2)
	assert_int(pokedex.defeated(&"mew")).is_equal(0)
	assert_int(pokedex.times_caught(&"rattata")).is_equal(1)
	assert_str(pokedex.dex).is_equal("kanto")
	# A save from before battles counts none defeated, nor caught.
	pokedex.restore({"seen": {}, "caught": {}, "dexes": ["national"], "dex": "national"})
	assert_int(pokedex.defeated(&"rattata")).is_equal(0)
	assert_int(pokedex.times_caught(&"rattata")).is_equal(0)


func test_each_species_caught_is_counted_set_at_0_at_least_an_unknown_one_not() -> void:
	var pokedex := _world.pokedex
	pokedex.count_caught(&"rattata")
	pokedex.count_caught(&"rattata")
	pokedex.count_caught(&"glitch")
	assert_array([pokedex.times_caught(&"rattata"), pokedex.times_caught(&"glitch")]).is_equal(
		[2, 0]
	)
	pokedex.set_times_caught(&"rattata", 5)
	pokedex.set_times_caught(&"glitch", 5)
	assert_array([pokedex.times_caught(&"rattata"), pokedex.times_caught(&"glitch")]).is_equal(
		[5, 0]
	)
	pokedex.set_times_caught(&"rattata", -3)
	assert_int(pokedex.times_caught(&"rattata")).is_equal(0)


func test_a_form_unseen_or_uncaught_a_species_with_none_left_not_seen() -> void:
	var pokedex := _world.pokedex
	pokedex.catch(&"rattata", 0)
	pokedex.catch(&"rattata", 1)
	pokedex.uncatch(&"rattata", 1)
	assert_array([pokedex.forms_seen(&"rattata"), pokedex.forms_caught(&"rattata")]).is_equal(
		[[0, 1], [0]]
	)
	pokedex.unsee(&"rattata", 0)
	assert_array([pokedex.forms_seen(&"rattata"), pokedex.forms_caught(&"rattata")]).is_equal(
		[[1], []]
	)
	assert_bool(pokedex.is_caught(&"rattata")).is_false()
	pokedex.unsee(&"rattata", 1)
	assert_bool(pokedex.is_seen(&"rattata")).is_false()
	# Every form; a form not seen, nothing.
	pokedex.catch(&"pikachu", 0)
	pokedex.catch(&"pikachu", 2)
	pokedex.unsee(&"pikachu", 5)
	assert_array(pokedex.forms_seen(&"pikachu")).is_equal([0, 2])
	pokedex.uncatch(&"pikachu")
	assert_array([pokedex.is_seen(&"pikachu"), pokedex.is_caught(&"pikachu")]).is_equal(
		[true, false]
	)
	pokedex.unsee(&"pikachu")
	assert_bool(pokedex.is_seen(&"pikachu")).is_false()
	pokedex.unsee(&"mew", 0)
	assert_bool(pokedex.is_seen(&"mew")).is_false()


func test_each_species_defeated_is_set_at_0_at_least_an_unknown_one_not() -> void:
	var pokedex := _world.pokedex
	pokedex.defeat(&"rattata")
	pokedex.set_defeated(&"rattata", 7)
	pokedex.set_defeated(&"glitch", 7)
	assert_array([pokedex.defeated(&"rattata"), pokedex.defeated(&"glitch")]).is_equal([7, 0])
	pokedex.set_defeated(&"rattata", -1)
	assert_int(pokedex.defeated(&"rattata")).is_equal(0)
