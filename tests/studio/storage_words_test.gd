extends GdUnitTestSuite

# Studio's `$storage` words (feature 37): the current box, a Pokémon stored,
# a box's Pokémon, name and wallpaper, a place read, emptied and filled, the
# Pokémon counted and gone through, a box added and removed.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioStorage := preload("res://addons/wildgrass/studio/studio_storage.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.write_json(
		"config/boxes.json", {"count": 3, "size": 4, "wallpapers": 5, "grows": false}
	)
	var species := WgSpecies.new()
	species.id = &"rattata"
	species.number = 19
	var form := WgSpeciesForm.new()
	form.base_stats.assign(
		{
			&"hp": 30,
			&"attack": 56,
			&"defense": 35,
			&"speed": 72,
			&"special_attack": 25,
			&"special_defense": 35
		}
	)
	species.forms.append(form)
	_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.pokemon.reset()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _rattata(level: int) -> WgPokemon:
	return _world.pokemon.make(&"rattata", level)


func _answers(asked: Dictionary) -> Dictionary:
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	return found


func test_a_pokemon_stored_and_the_current_box_and_battle_box() -> void:
	var stored := _rattata(5)
	_world.party.add(stored)
	await _world.run_script("storage.current_box = 2\nstorage.current_battle_box = 1")
	assert_array([_world.boxes.current, _world.boxes.current_battle]).is_equal([2, 1])
	await _world.run_script("set_gs(5, storage.store(actors.at(0)))")
	assert_object(_world.boxes.at(2, 0)).is_same(stored)
	assert_bool(_world.story.has(&"switch_5")).is_true()
	var asked := {
		"storage.current_box == 2 and storage.current_battle_box == 1": true,
		"storage.box_count() == 3 and storage.max_box() == 3": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	# None given: nowhere stored.
	assert_bool(_world.holds("storage.store(null)", null)).is_false()
	# Stored in box 0: true as well.
	_world.party.add(_rattata(7))
	await _world.run_script("storage.current_box = 0\nset_gs(6, storage.store(actors.at(0)))")
	assert_bool(_world.story.has(&"switch_6")).is_true()


func test_a_box_s_pokemon_name_and_wallpaper_its_index_wrapping() -> void:
	var stored := _rattata(5)
	_world.boxes.put(1, 2, stored)
	var asked := {
		"storage.get_box_content(1).size() == 4": true,
		"storage.get_box(4)[2].level == 5 and storage.get_box(1)[0] == null": true,
		"storage.get_box_name(0) == storage.get_box_name(3)": true,
		"storage.get_box_theme(1) == 2": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	await _world.run_script(
		'storage.set_box_name(4, "Team")\nstorage.set_box_theme(-1, 5)\nstorage.set_box_theme(0, 9)'
	)
	(
		assert_array([_world.boxes.name(1), _world.boxes.wallpaper(2), _world.boxes.wallpaper(0)])
		. is_equal(["Team", 5, 1])
	)
	assert_bool(_world.holds('storage.get_box_name(1) == "Team"', null)).is_true()


func test_a_place_of_the_current_box_read_emptied_and_filled_never_over_one() -> void:
	var first := _rattata(5)
	var second := _rattata(7)
	_world.boxes.current = 1
	_world.boxes.put(1, 0, first)
	_world.party.add(second)
	var asked := {
		"storage.slot_contain_pokemon(0) and storage.info(0).level == 5": true,
		"storage.slot_contain_pokemon(1)": false,
		"storage.info(1) == null": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	await _world.run_script("set_gs(5, storage.store_pokemon_at(actors.at(0), 0))")
	assert_array([_world.boxes.at(1, 0), _world.story.has(&"switch_5")]).is_equal([first, false])
	await _world.run_script("storage.store_pokemon_at(actors.at(0), 3)")
	assert_object(_world.boxes.at(1, 3)).is_same(second)
	assert_bool(_world.holds("storage.remove_pokemon_at(0).level == 5", null)).is_true()
	assert_object(_world.boxes.at(1, 0)).is_null()
	await _world.run_script("storage.remove(3)")
	assert_object(_world.boxes.at(1, 3)).is_null()
	assert_bool(_world.holds("storage.remove(3) == null", null)).is_true()


func test_the_pokemon_counted_alive_or_not_and_gone_through() -> void:
	var fainted := _rattata(5)
	_world.boxes.put(0, 1, fainted)
	# Put in after: the boxes heal what they get.
	fainted.set_hp(0)
	_world.boxes.put(2, 3, _rattata(9))
	var asked := {
		"storage.count_pokemon() == 2": true,
		"storage.count_pokemon(false) == 1": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	# In order: box 0 first, each level written after the ones before.
	await _world.run_script("storage.each_pokemon(func(p): set_gv(5, gv(5) * 100 + p.level))")
	assert_int(_world.story.value(&"variable_5")).is_equal(509)


func test_a_box_added_named_and_an_empty_one_removed_not_the_last() -> void:
	_world.boxes.put(0, 0, _rattata(5))
	await _world.run_script('storage.add_box("Extra")')
	assert_array([_world.boxes.count(), _world.boxes.name(3)]).is_equal([4, "Extra"])
	assert_bool(_world.holds("storage.delete_box(0)", null)).is_false()
	await _world.run_script("storage.delete_box(1)")
	assert_array([_world.boxes.count(), _world.boxes.name(2)]).is_equal([3, "Extra"])


func test_the_words_answer_nothing_without_the_boxes() -> void:
	var words := _StudioStorage.new(null)
	words.current_box = 3
	words.current_battle_box = 2
	words.set_box_name(0, "x")
	words.set_box_theme(0, 2)
	words.add_box("x")
	words.each_pokemon(func(_p: Variant) -> void: pass)
	(
		assert_array(
			[
				words.current_box,
				words.current_battle_box,
				words.store(null),
				words.box_count(),
				words.get_box_content(0),
				words.get_box_name(0),
				words.get_box_theme(0),
				words.remove_pokemon_at(0),
				words.info(0),
				words.store_pokemon_at(null, 0),
				words.count_pokemon(),
				words.delete_box(0),
			]
		)
		. is_equal([0, 0, false, 0, [], "", 0, null, null, false, 0, false])
	)
