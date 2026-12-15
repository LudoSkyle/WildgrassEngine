extends GdUnitTestSuite

# Studio's words for roaming Pokémon (`$wild_battle.add_roaming_pokemon` and
# the rest), as the reference's scripts call them: its two routes by
# `proc_id`, Studio's map numbers and zone types; and `$user_data` keeping
# the roaming Pokémon itself, as the reference's does.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioWildBattle := preload("res://addons/wildgrass/studio/studio_wild_battle.gd")
const StudioUserData := preload("res://addons/wildgrass/studio/studio_user_data.gd")
const StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

var _world: World
var _roaming: WgRoaming


func before_test() -> void:
	_world = World.new(self)
	_roaming = _world.encounters.roaming
	var species := WgSpecies.new()
	species.id = &"latias"
	species.name = "Latias"
	species.number = 380
	var form := WgSpeciesForm.new()
	form.female_rate = 100.0
	form.base_stats.assign(
		{
			&"hp": 80,
			&"attack": 80,
			&"defense": 90,
			&"speed": 110,
			&"special_attack": 110,
			&"special_defense": 130
		}
	)
	form.abilities.assign([&"levitate"])
	species.forms.append(form)
	_world.species.register(species)
	var hardy := WgNature.new()
	hardy.id = &"hardy"
	_world.natures.register(hardy)
	_world.pokemon.reset()
	_world.maps.current_id = &"hub"
	StudioWildBattle.routes[9] = {"maps": [19, 20], "zone_type": 2, "tag": 3}


func after_test() -> void:
	StudioWildBattle.routes.erase(9)
	_world.root.free()
	_world.cleanup()


func test_the_reference_s_routes_by_proc_id_its_map_numbers_and_zone_types() -> void:
	assert_that(StudioWildBattle.routes[0]).is_equal({"maps": [1], "zone_type": 1, "tag": 1})
	assert_that(StudioWildBattle.routes[1]).is_equal({"maps": [5, 20], "zone_type": 1, "tag": 0})
	await _world.run_script(
		(
			'var pokemon := wild_battle.add_roaming_pokemon(3, 9, {"id": &"latias", "level": 40})\n'
			+ 'user_data.set_value("roaming_eon", pokemon)'
		)
	)
	var roamers := _roaming.all()
	assert_int(roamers.size()).is_equal(1)
	var roamer := roamers[0]
	assert_str(roamer.pokemon.species).is_equal("latias")
	assert_int(roamer.pokemon.level).is_equal(40)
	assert_array(roamer.maps).is_equal([&"hub", &"harbour"])
	assert_str(roamer.terrain).is_equal("tall_grass")
	assert_int(roamer.area).is_equal(3)
	assert_int(roamer.chance).is_equal(3)
	assert_bool(_world.holds('wild_battle.roaming(user_data.value("roaming_eon"))', null)).is_true()


func test_a_route_s_map_unnumbered_is_logged_an_unknown_route_adds_none() -> void:
	var latias := StudioPokemon.new(_world.pokemon.make(&"latias", 40), _world.texts)
	var words := StudioWildBattle.new(_world.encounters, _world.player, _world.events)
	var added := words.add_roaming_pokemon(1, 1, latias)
	assert_object(added.pokemon).is_same(latias.pokemon)
	assert_array(_roaming.all()[0].maps).is_equal([&"harbour"])
	assert_str(_roaming.all()[0].terrain).is_equal("grass")
	assert_array(_world.logged_lines("no map numbered 5")).is_not_empty()
	assert_object(words.add_roaming_pokemon(1, 7, latias)).is_null()
	assert_array(_world.logged_lines("no route 7")).is_not_empty()
	assert_object(words.add_roaming_pokemon(1, 1, null)).is_null()
	assert_int(_roaming.all().size()).is_equal(1)


func test_removed_listed_each_and_spotted_by_the_world_map() -> void:
	var words := StudioWildBattle.new(_world.encounters, _world.player, _world.events)
	var latias := words.add_roaming_pokemon(1, 9, _world.pokemon.make(&"latias", 40))
	assert_bool(words.roaming(latias)).is_true()
	assert_array(words.roaming_pokemons()).is_equal(_roaming.all())
	var seen: Array[String] = []
	words.each_roaming_pokemon(func(pokemon: StudioPokemon) -> void: seen.append(pokemon.name))
	assert_array(seen).is_equal(["Latias"])
	words.on_map_viewed()
	assert_bool(_roaming.all()[0].spotted).is_true()
	words.remove_roaming_pokemon(latias)
	assert_bool(words.roaming(latias)).is_false()
	assert_array(_roaming.all()).is_empty()


func test_user_data_reads_the_roaming_pokemon_itself_and_after_its_battle_the_fainted_one() -> void:
	var kept := StudioUserData.new(_world.events)
	_roaming.fought.connect(kept.keep_roamer)
	var latias := _world.pokemon.make(&"latias", 40)
	var roamer := _roaming.add(latias, [&"harbour"])
	kept.set_value("roaming_eon", latias)
	# The battle wounds it: read as it is, not as kept.
	latias.hp = 7
	assert_int((kept.value("roaming_eon") as StudioPokemon).hp).is_equal(7)
	# Fainted, it roams no more; read still fainted, as the reference's.
	latias.hp = 0
	_roaming.ended(roamer, &"won")
	assert_array(_roaming.all()).is_empty()
	var read := kept.value("roaming_eon") as StudioPokemon
	assert_bool(read.dead()).is_true()
	# Healed and made to roam again: that one is read.
	read.cure()
	read.hp = read.max_hp
	StudioWildBattle.new(_world.encounters, _world.player, _world.events).add_roaming_pokemon(
		1, 9, read
	)
	assert_bool((kept.value("roaming_eon") as StudioPokemon).dead()).is_false()


func test_a_kept_pokemon_of_another_code_or_outside_user_data_is_left_as_it_was() -> void:
	var kept := StudioUserData.new(_world.events)
	var other := _world.pokemon.make(&"latias", 30)
	kept.set_value("other", other)
	kept.set_value("level", 3)
	var latias := _world.pokemon.make(&"latias", 40)
	latias.code = other.code + 1
	var roamer := _roaming.add(latias, [&"harbour"])
	# The same Pokémon's data outside `$user_data`: not Studio's to keep.
	var elsewhere := JSON.stringify(latias.to_data())
	_world.story.set_value(&"elsewhere", elsewhere)
	latias.hp = 0
	kept.keep_roamer(roamer, &"won")
	assert_bool((kept.value("other") as StudioPokemon).dead()).is_false()
	assert_int(kept.value("level")).is_equal(3)
	assert_str(_world.story.value(&"elsewhere")).is_equal(elsewhere)
