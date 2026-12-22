extends GdUnitTestSuite

# The interpreter's words on the party, the bag and the player's back
# (feature 23): Pokémon withdrawn by species or place, the bag's other
# names, its pockets' order, its shortcuts and last battle item.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioBag := preload("res://addons/wildgrass/studio/studio_bag.gd")
const _StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for spec: Array in [[&"pikachu", 25], [&"eevee", 133]]:
		var species := WgSpecies.new()
		species.id = spec[0]
		species.number = spec[1]
		var form := WgSpeciesForm.new()
		form.base_stats.assign(
			{
				&"hp": 35,
				&"attack": 55,
				&"defense": 40,
				&"speed": 90,
				&"special_attack": 50,
				&"special_defense": 50
			}
		)
		form.moves.assign([{"move": &"tackle", "how": &"level", "level": 1}])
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
	# Three items of Studio's medicine pocket (6), their numbers and
	# positions not in their names' order.
	for spec: Array in [
		[&"potion", "Potion", 1], [&"zinc", "Zinc", 3], [&"antidote", "Antidote", 9]
	]:
		var item := WgItem.new()
		item.id = spec[0]
		item.name = spec[1]
		item.pocket = &"medicine"
		item.data["number"] = spec[2]
		item.position = spec[2]
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _add(species: StringName, level := 5) -> WgPokemon:
	var made := _world.pokemon.make(species, level)
	_world.party.add(made)
	return made


func _species() -> Array[StringName]:
	var found: Array[StringName] = []
	for pokemon in _world.party.all():
		found.append(pokemon.species)
	return found


func test_the_first_pokemon_of_a_species_withdrawn_by_symbol_or_number() -> void:
	for species: StringName in [&"pikachu", &"eevee", &"pikachu", &"pikachu", &"eevee"]:
		_add(species)
	await _world.run_script("withdraw_pokemon(&'pikachu')")
	assert_array(_species()).is_equal([&"eevee", &"pikachu", &"pikachu", &"eevee"])
	_add(&"pikachu")
	await _world.run_script("withdraw_pokemon(25, 2)")
	assert_array(_species()).is_equal([&"eevee", &"eevee", &"pikachu"])
	await _world.run_script("withdraw_pokemon(25, 5)")
	assert_array(_species()).is_equal([&"eevee", &"eevee"])
	await _world.run_script("retirer_pokemon(133, 0)\nwithdraw_pokemon(&'mew')")
	assert_array(_species()).is_equal([&"eevee", &"eevee"])
	await _world.run_script("retirer_pokemon(133)")
	assert_array(_species()).is_equal([&"eevee"])


func test_a_pokemon_withdrawn_at_its_place_the_last_from_the_end() -> void:
	var first := _add(&"pikachu", 7)
	_add(&"eevee", 9)
	_add(&"pikachu", 11)
	assert_bool(_world.holds("withdraw_pokemon_at(-1).level == 11", null)).is_true()
	assert_array(_species()).is_equal([&"pikachu", &"eevee"])
	assert_bool(_world.holds("retirer_pokemon_index(1).level == 9", null)).is_true()
	assert_bool(_world.holds("withdraw_pokemon_at(3) == null", null)).is_true()
	assert_bool(_world.holds("withdraw_pokemon_at(-4) == null", null)).is_true()
	assert_array(_world.party.all()).is_equal([first])


func test_the_player_s_back_given_kept_in_the_story_emptied_by_nothing() -> void:
	await _world.run_script("set_player_back('hero_02')")
	assert_str(str(_world.story.value(_StudioBattlePlayer.BACK))).is_equal("hero_02")
	await _world.run_script("set_player_back(null)")
	assert_str(str(_world.story.value(_StudioBattlePlayer.BACK))).is_empty()


func test_the_bag_s_other_names_and_whether_it_is_empty() -> void:
	assert_bool(_world.holds("bag.empty()", null)).is_true()
	await _world.run_script("bag.store_item(&'potion', 3)\nbag.store_item(9)")
	assert_array([_world.bag.count(&"potion"), _world.bag.count(&"antidote")]).is_equal([3, 1])
	assert_bool(_world.holds("bag.empty()", null)).is_false()
	await _world.run_script("bag.drop_item(&'potion', 2)\nbag.drop_item(9)")
	assert_array([_world.bag.count(&"potion"), _world.bag.count(&"antidote")]).is_equal([1, 0])
	# Locked, it reads empty.
	await _world.run_script("bag.locked = true")
	assert_bool(_world.holds("bag.empty()", null)).is_true()


func test_a_pocket_s_order_by_studio_s_number_sorted_by_position_or_name() -> void:
	for id: StringName in [&"antidote", &"potion", &"zinc"]:
		_world.bag.add(id)
	var asked := {
		"bag.get_order(6) == [&'antidote', &'potion', &'zinc']": true,
		"bag.reset_order(6) == [&'potion', &'zinc', &'antidote']": true,
		"bag.get_order(6) == [&'potion', &'zinc', &'antidote']": true,
		"bag.sort_alpha(6) == [&'antidote', &'potion', &'zinc']": true,
		"bag.sort_ids(6) == [&'potion', &'zinc', &'antidote']": true,
		"bag.get_order(99).is_empty() and bag.get_order(&'medicine').is_empty()": true,
		# Studio's pockets by number only.
		"bag.get_order('6').is_empty()": true,
	}
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	assert_dict(found).is_equal(asked)
	var backwards := "bag.sort_alpha(6, true) == [&'zinc', &'potion', &'antidote']"
	assert_bool(_world.holds(backwards, null)).is_true()
	assert_bool(_world.holds("bag.get_order(6)[0] == &'zinc'", null)).is_true()


func test_the_favourites_the_shortcuts_and_the_last_battle_item() -> void:
	_world.bag.add(&"potion")
	_world.bag.add(&"zinc")
	_world.bag.register(&"zinc", &"left")
	_world.bag.register(&"potion")
	var asked := {
		"bag.get_order(&'favorites') == [&'zinc', &'potion']": true,
		"bag.get_order(8) == [&'zinc', &'potion']": true,
		"bag.shortcuts() == [&'__undef__', &'zinc', &'__undef__', &'__undef__']": true,
		"bag.get_shortcuts() == bag.shortcuts()": true,
		"bag.last_battle_item().is_empty()": true,
	}
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	assert_dict(found).is_equal(asked)
	await _world.run_script("bag.last_battle_item_db_symbol = &'potion'")
	assert_str(str(_world.bag.last_battle_item())).is_equal("potion")
	assert_bool(_world.holds("bag.last_battle_item() == &'potion'", null)).is_true()


func test_the_bag_s_words_answer_nothing_without_a_bag() -> void:
	var bag := _StudioBag.new(null, null)
	bag.last_battle_item_db_symbol = &"potion"
	(
		assert_array(
			[
				bag.empty(),
				bag.get_order(6),
				bag.reset_order(6),
				bag.sort_alpha(6, true),
				bag.shortcuts(),
				bag.last_battle_item(),
			]
		)
		. is_equal(
			[true, [], [], [], [&"__undef__", &"__undef__", &"__undef__", &"__undef__"], &""]
		)
	)
