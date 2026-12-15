extends GdUnitTestSuite

# Studio's words for events' scripts on what they keep for the game
# (`$user_data`, feature 22): flags, numbers, texts and Pokémon, in the story.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioUserData := preload("res://addons/wildgrass/studio/studio_user_data.gd")
const StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

var _world: World
var _kept: StudioUserData


func before_test() -> void:
	_world = World.new(self)
	_kept = StudioUserData.new(_world.events)
	var species := WgSpecies.new()
	species.id = &"rotom"
	species.number = 479
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 50,
			&"attack": 50,
			&"defense": 77,
			&"speed": 91,
			&"special_attack": 95,
			&"special_defense": 77
		}
	)
	form.abilities.assign([&"levitate"])
	species.forms.append(form)
	_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.pokemon.reset()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _rotom() -> WgPokemon:
	var made := _world.pokemon.make(&"rotom", 30)
	made.code = 123456
	return made


func test_a_script_keeps_a_flag_and_reads_it_back() -> void:
	await _world.run_script('user_data.set_value("battle_arena_win.3", true)')
	assert_bool(_world.story.has(&"user_data.battle_arena_win.3")).is_true()
	assert_bool(_world.holds('user_data.value("battle_arena_win.3") == true', null)).is_true()
	assert_bool(_world.holds('user_data.value("battle_arena_win.2") == null', null)).is_true()

	await _world.run_script('user_data.set_value("battle_arena_win.3", false)')
	assert_bool(_world.story.has(&"user_data.battle_arena_win.3")).is_false()
	assert_that(_kept.value("battle_arena_win.3")).is_null()


func test_numbers_and_texts_are_the_story_s_values_one_kind_at_a_time() -> void:
	_kept.set_value("wins", true)
	_kept.set_value("wins", 7)
	assert_bool(_world.story.has(&"user_data.wins")).is_false()
	assert_int(_world.story.value(&"user_data.wins")).is_equal(7)
	assert_int(_kept.value("wins")).is_equal(7)

	_kept.set_value("team", &"fire")
	assert_str(_world.story.value(&"user_data.team")).is_equal("fire")
	_kept.set_value("ratio", 0.5)
	assert_float(_kept.value("ratio")).is_equal(0.5)

	_kept.set_value("wins", true)
	assert_bool(_world.story.has_value(&"user_data.wins")).is_false()
	assert_bool(_kept.value("wins")).is_true()


func test_nothing_kept_erases_every_kind() -> void:
	_kept.set_value("a", true)
	_kept.set_value("b", 3)
	_kept.set_value("c", _rotom())
	for key: String in ["a", "b", "c"]:
		_kept.set_value(key, null)
		assert_that(_kept.value(key)).is_null()
	assert_bool(_world.story.has(&"user_data.a")).is_false()
	assert_bool(_world.story.has_value(&"user_data.b")).is_false()
	assert_bool(_world.story.has_value(&"user_data_pokemon.c")).is_false()


func test_a_pokemon_out_of_the_party_is_kept_as_its_data_a_change_kept_again() -> void:
	var rotom := _rotom()
	rotom.set_hp(10)
	_kept.set_value("basement_rotom", StudioPokemon.new(rotom, _world.texts))
	assert_bool(_world.story.has_value(&"user_data_pokemon.basement_rotom")).is_true()
	assert_bool(_world.story.has_value(&"user_data.basement_rotom")).is_false()
	assert_array(_world.logged).is_empty()

	var read: StudioPokemon = _kept.value("basement_rotom")
	assert_bool(read.pokemon == rotom).is_false()
	assert_str(String(read.db_symbol)).is_equal("rotom")
	assert_int(read.hp).is_equal(10)
	assert_int(read.max_hp).is_equal(rotom.max_hp())

	read.hp = read.max_hp
	assert_int((_kept.value("basement_rotom") as StudioPokemon).hp).is_equal(10)
	_kept.set_value("basement_rotom", read)
	assert_int((_kept.value("basement_rotom") as StudioPokemon).hp).is_equal(rotom.max_hp())


func test_a_pokemon_of_the_party_reads_as_the_party_s_one_as_it_is_now() -> void:
	var other := _rotom()
	other.code = 99
	var egg := _rotom()
	egg.steps_left = 100
	_world.party.add(other)
	_world.party.add(egg)
	await _world.run_script('user_data.set_value("elm_egg", party.at(1))')

	egg.steps_left = 0
	var read: StudioPokemon = _kept.value("elm_egg")
	assert_bool(read.pokemon == egg).is_true()
	assert_bool(_world.holds('user_data.value("elm_egg").egg()', null)).is_false()

	_world.party.remove(1)
	assert_bool((_kept.value("elm_egg") as StudioPokemon).egg()).is_true()


func test_a_pokemon_survives_the_save() -> void:
	_kept.set_value("froslass_quest", _rotom())
	var saved := _world.story.state()
	_world.story.reset()
	assert_that(_kept.value("froslass_quest")).is_null()
	_world.story.restore(JSON.parse_string(JSON.stringify(saved)))
	var read: StudioPokemon = _kept.value("froslass_quest")
	assert_int(read.level).is_equal(30)
	assert_int(read.pokemon.code).is_equal(123456)


func test_what_cannot_be_kept_is_refused_with_its_key_and_type_the_old_one_kept() -> void:
	_kept.set_value("player_team", true)
	_kept.set_value("player_team", [1, 2])
	_kept.set_value("player_team", {"a": 1})
	_kept.set_value("player_team", _world.root)
	assert_bool(_kept.value("player_team")).is_true()
	assert_int(_world.logged.size()).is_equal(3)
	var refused := _world.logged_lines("user_data: 'player_team' cannot keep a")
	assert_int(refused.size()).is_equal(3)
	assert_str(refused[0]).contains("Array")
	assert_str(refused[1]).contains("Dictionary")
	assert_str(refused[2]).contains("Node")


func test_a_kept_text_not_a_pokemon_s_data_reads_nothing() -> void:
	_world.story.set_value(&"user_data_pokemon.broken", "[1, 2]")
	assert_that(_kept.value("broken")).is_null()


func test_without_a_party_nor_a_maker_a_pokemon_reads_as_its_copy() -> void:
	_world.party.add(_rotom())
	_kept.set_value("rotom", _world.party.at(0))
	_world.events.party = null
	_world.events.pokemon = null
	var read: StudioPokemon = _kept.value("rotom")
	assert_bool(read.pokemon == _world.party.at(0)).is_false()
	assert_int(read.pokemon.code).is_equal(123456)


func test_a_pokemon_s_character_name_its_shiny_or_female_sheet_first_else_000() -> void:
	var form := _world.species.find(&"rotom").forms[0]
	var made := _rotom()
	made.gender = WgPokemon.Gender.MALE
	made.set_shiny(false)
	var seen := StudioPokemon.new(made, _world.texts)
	assert_str(seen.character_name).is_equal("000")
	var folder := "res://graphics/characters/"
	form.pictures[&"character"] = folder + "479.png"
	form.pictures[&"character_female"] = folder + "479f.png"
	form.pictures[&"character_shiny"] = folder + "479s.png"
	assert_str(seen.character_name).is_equal("479")
	made.gender = WgPokemon.Gender.FEMALE
	assert_str(seen.character_name).is_equal("479f")
	made.set_shiny(true)
	assert_str(seen.character_name).is_equal("479s")
	form.pictures[&"character_shiny_female"] = folder + "479sf.png"
	assert_str(seen.character_name).is_equal("479sf")
	made.gender = WgPokemon.Gender.MALE
	var sheet := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	sheet.resource_path = folder + "loaded.png"
	form.pictures[&"character_shiny"] = sheet
	assert_str(seen.character_name).is_equal("loaded")


func test_a_kept_pokemon_s_sheet_shows_on_an_event() -> void:
	var characters := _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(characters)
	Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(characters + "479.png")
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_world.species.find(&"rotom").forms[0].pictures[&"character"] = characters + "479.png"
	_kept.set_value("player_team.0", _rotom())
	var event := _world.event_at(Vector2i(2, 3), 4)
	var sprite := event.get_node(event.sprite) as WgCharacterSprite
	var before := sprite.sheet
	await _world.run_script(
		'ge(4).set_appearance(user_data.value("player_team.0").character_name)', event
	)
	assert_object(sprite.sheet).is_not_null()
	assert_object(sprite.sheet).is_not_same(before)
