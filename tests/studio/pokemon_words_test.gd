extends GdUnitTestSuite

# Studio's words for events' scripts on a Pokémon (feature 22): one stored
# in a box, an egg given, received or found, a nickname asked, a move
# forgotten, the Hidden Power's type, the PC searched, a move known by
# Studio's number; a hash's egg, memo, catch rate and Pokérus.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioZones := preload("res://addons/wildgrass/studio/studio_zones.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_data()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Togepi (175) and Porygon (137), the moves they learn, Dive as Studio's
## number 291.
func _data() -> void:
	for row: Array in [[&"togepi", 175, 2560], [&"porygon", 137, 5120]]:
		var species := WgSpecies.new()
		species.id = row[0]
		species.number = row[1]
		species.name = String(row[0]).capitalize()
		var form := WgSpeciesForm.new()
		form.hatch_steps = row[2]
		form.abilities.assign([&"hustle", &"serene_grace", &"super_luck"])
		form.moves.assign([{"move": &"tackle", "how": &"level", "level": 1}])
		species.forms.append(form)
		_world.species.register(species)
	for row: Array in [[&"tackle", 33], [&"growl", 45], [&"dive", 291], [&"surf", 57]]:
		var move := WgMove.new()
		move.id = row[0]
		move.number = row[1]
		move.pp = 20
		_world.moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.pokemon.reset()


func test_store_pokemon_sends_one_to_a_box_with_room_in_the_party_the_switch_set() -> void:
	_world.sandbox.write_json("config/party.json", {"size": 6, "stored_flag": "switch_9"})
	await _world.run_script('set_gs(3, store_pokemon(&"togepi", 30).level == 30)')
	assert_bool(_world.story.has(&"switch_3")).is_true()
	assert_int(_world.party.size()).is_equal(0)
	assert_array([_world.boxes.at(0, 0).species, _world.boxes.at(0, 0).level]).is_equal(
		[&"togepi", 30]
	)
	assert_bool(_world.story.has(&"switch_9")).is_true()
	# A Pokémon given is stored as it is; a level out of bounds stores none.
	await _world.run_script(
		(
			'store_pokemon(pokemon_from_hash({id = &"porygon", level = 12}))\n'
			+ 'set_gs(4, store_pokemon(&"porygon", 0) == null)'
		)
	)
	assert_array([_world.boxes.at(0, 1).species, _world.boxes.at(0, 1).level]).is_equal(
		[&"porygon", 12]
	)
	assert_bool(_world.story.has(&"switch_4")).is_true()
	assert_array(_world.logged_lines("level 0 is out of bounds")).has_size(1)
	# Full boxes: none, said so.
	_world.boxes.config().grows = false
	while _world.boxes.can_store():
		_world.boxes.store(_world.pokemon.make(&"togepi", 5))
	await _world.run_script('set_gs(5, store_pokemon(&"togepi", 5) == null)')
	assert_bool(_world.story.has(&"switch_5")).is_true()
	assert_array(_world.logged_lines("store_pokemon: the boxes are full")).has_size(1)


func test_add_egg_gives_an_egg_of_studio_s_hash_holding_nothing_its_steps_its_form_s() -> void:
	await _world.run_script(
		(
			'var egg = add_egg({id = &"togepi", level = 1, ability = &"super_luck",'
			+ ' item = &"oran_berry"})\nuser_data.set_value("elm_egg", egg)'
		)
	)
	var egg := _world.party.at(0)
	assert_array([egg.species, egg.level, egg.ability, egg.held_item, egg.steps_left]).is_equal(
		[&"togepi", 1, &"super_luck", &"", 2560]
	)
	assert_array([egg.egg_how, egg.egg_at > 0]).is_equal([&"received", true])
	assert_bool(_world.holds('user_data.value("elm_egg").egg()', null)).is_true()
	# By its species alone, or a Pokémon given; none of an unknown species.
	await _world.run_script(
		'add_egg(&"porygon", &"found")\nset_gs(3, add_egg(&"missingno") == null)'
	)
	assert_str(_world.party.at(1).egg_how).is_equal("found")
	(
		assert_array(
			[_world.party.at(1).species, _world.party.at(1).level, _world.party.at(1).steps_left]
		)
		. is_equal([&"porygon", 1, 5120])
	)
	assert_bool(_world.story.has(&"switch_3")).is_true()
	await _world.run_script('add_egg(pokemon_from_hash({id = &"togepi", level = 3}))')
	assert_array([_world.party.at(2).level, _world.party.at(2).is_egg()]).is_equal([3, true])


func test_a_hash_gives_its_egg_s_zone_day_and_how_its_own_catch_rate_and_its_pokerus() -> void:
	var zone := WgZone.new()
	zone.id = &"zone_4"
	zone.set_meta(StudioZones.NUMBER, 4)
	_world.zones.register(zone)
	var made := 'add_pokemon(pokemon_from_hash({id = &"togepi", level = 5, %s}))'
	await (
		_world
		. run_script(
			(
				"\n"
				. join(
					[
						(
							made
							% (
								"egg_in = 4, egg_at = 99, memo_text = [28, 29], rareness = 300, "
								+ "force_pokerus = true, strain = 6"
							)
						),
						(
							made
							% (
								"memo_text = [28, 31], rareness = 45, pokerus_cured = true, "
								+ "strain = 20"
							)
						),
						made % "force_pokerus_cured = true, force_pokerus = true, strain = 0",
						made % "force_pokerus = true, no_pokerus = true, memo_text = [28, 25]",
						made % "force_pokerus = true, memo_text = [28, 7], strain = 2",
					]
				)
			)
		)
	)
	var got := []
	for at in 5:
		var each := _world.party.at(at)
		got.append([each.egg_in, each.egg_at, each.egg_how, each.own_catch_rate, each.pokerus])
	(
		assert_array(got)
		. is_equal(
			[
				[&"zone_4", 99, &"found", 255, 0x63],
				[&"", 0, &"received", 45, 0xF0],
				[&"", 0, &"", -1, 0x10],
				[&"", 0, &"", -1, 0],
				[&"", 0, &"", -1, 0x23],
			]
		)
	)
	# The memo text alone not handled: the Pokérus keys are.
	assert_array(_world.logged_lines("of a Pokémon's hash")).is_equal(
		["WARN not handled yet: the memo text [28, 7] of a Pokémon's hash"]
	)
	# A strain not given is drawn, 1 to 15, its days as the strain says.
	var drawn := {}
	_world.pokemon.random.seed = 5
	for _try in 150:
		await _world.run_script(made % "force_pokerus = true")
		var pokerus := _world.party.at(5).pokerus
		drawn[pokerus >> 4] = pokerus & 0x0F == (pokerus >> 4) % 4 + 1
		_world.party.remove(5)
	assert_array(drawn.keys()).contains_exactly_in_any_order(range(1, 16))
	assert_array(drawn.values().filter(func(right: bool) -> bool: return not right)).is_empty()


func test_rename_pokemon_asks_the_nickname_of_the_party_s_pokemon_at_an_index() -> void:
	_world.party.add(_world.pokemon.make(&"togepi", 5))
	_world.party.add(_world.pokemon.make(&"porygon", 5))
	var done := [false]
	var run := func() -> void:
		await _world.run_script("await rename_pokemon(1, 5)")
		done[0] = true
	run.call()
	var naming := _world.screens.top() as WgNamingScreen
	assert_object(naming).is_not_null()
	assert_int(naming.max_length).is_equal(5)
	for _letter in naming.chars.size():
		naming.remove_char()
	for letter in "Pixel":
		naming.add_char(letter)
	naming.confirm()
	await get_tree().process_frame
	assert_bool(done[0]).is_true()
	assert_array([_world.party.at(0).nickname, _world.party.at(1).nickname]).is_equal(["", "Pixel"])
	await _world.run_script("rename_pokemon(4)")
	assert_array(_world.logged_lines("rename_pokemon: no Pokémon 4")).has_size(1)


## A Pokémon whose IVs are odd for `odd` only.
func _with_odd(odd: Array[StringName]) -> WgPokemon:
	var made := _world.pokemon.make(&"porygon", 5)
	for stat in WgPokemon.STATS:
		made.ivs[stat] = 31 if stat in odd else 30
	return made


func test_the_hidden_power_s_type_read_from_each_iv_s_lowest_bit_hp_first() -> void:
	_world.party.add(_with_odd([]))
	_world.party.add(_with_odd(WgPokemon.STATS))
	_world.party.add(_with_odd([&"speed"]))
	_world.party.add(_with_odd([&"special_attack"]))
	_world.party.add(_with_odd([&"hp", &"defense"]))
	_world.party.add(_with_odd([&"special_defense"]))
	await _world.run_script(
		(
			"for index in 6:\n\tset_gv(index + 1, pokemon_hidden_power(index))\n"
			+ "set_gv(7, pokemon_hidden_power(actors.at(5)))\n"
			+ "set_gv(8, pokemon_hidden_power(6))"
		)
	)
	var types := []
	for variable in range(1, 9):
		types.append(_world.story.value(StringName("variable_%d" % variable)))
	assert_array(types).is_equal(
		[&"fighting", &"dark", &"flying", &"ground", &"flying", &"steel", &"steel", &""]
	)


func test_forget_skill_moves_the_next_ones_up_and_forgets_it_was_learnt_if_asked() -> void:
	var known := _world.pokemon.make(&"porygon", 5)
	for move: StringName in [&"growl", &"surf", &"dive"]:
		known.learn(move)
	_world.party.add(known)
	await _world.run_script('actors.at(0).forget_skill(&"growl")')
	(
		assert_array(known.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle", &"surf", &"dive"])
	)
	assert_bool(&"growl" in known.learnt_moves).is_true()
	await _world.run_script('actors.at(0).forget_skill(&"surf", true)')
	(
		assert_array(known.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle", &"dive"])
	)
	assert_bool(&"surf" in known.learnt_moves).is_false()
	assert_bool(&"dive" in known.learnt_moves).is_true()


func test_storage_any_pokemon_asks_of_each_one_of_the_boxes_not_the_battle_boxes() -> void:
	var boxes := _world.party.boxes
	boxes.config().battle_boxes = 1
	var asks := func() -> bool:
		return _world.holds(
			'storage.any_pokemon(func(pkm): return pkm.db_symbol == &"porygon")', null
		)
	assert_bool(asks.call()).is_false()
	boxes.put(0, 0, _world.pokemon.make(&"togepi", 5))
	boxes.battle_put(0, 1, _world.pokemon.make(&"porygon", 5))
	assert_bool(asks.call()).is_false()
	boxes.put(1, 4, _world.pokemon.make(&"porygon", 5))
	assert_bool(asks.call()).is_true()
	# Each one's name in the language shown.
	var words := Translation.new()
	words.locale = "en"
	words.add_message("species.togepi", "Togepi")
	TranslationServer.add_translation(words)
	_world.species.find(&"togepi").name = "species.togepi"
	var named := _world.holds('storage.any_pokemon(func(pkm): return pkm.name == "Togepi")', null)
	TranslationServer.remove_translation(words)
	assert_bool(named).is_true()


func test_has_skill_knows_a_move_by_studio_s_number_too() -> void:
	var diver := _world.pokemon.make(&"porygon", 5)
	diver.learn(&"dive")
	_world.party.add(_world.pokemon.make(&"togepi", 5))
	_world.party.add(diver)
	var asks := func(source: String) -> bool: return _world.holds(source, null)
	(
		assert_array(
			[
				asks.call("pokemon_party.has_skill(291)"),
				asks.call("pokemon_party.has_skill(291, true) == 1"),
				asks.call('pokemon_party.has_skill(&"dive")'),
				asks.call("pokemon_party.has_skill(57)"),
				asks.call("pokemon_party.has_skill(999)"),
				asks.call('pokemon_index(&"has_skill", 291) == 1'),
			]
		)
		. is_equal([true, true, true, false, false, true])
	)


func test_the_french_names_add_store_and_name_pokemon_as_the_english_ones() -> void:
	await _world.run_script(
		(
			'ajouter_pokemon(&"togepi", 7)\najouter_stocker_pokemon(&"porygon", 8)\n'
			+ 'ajouter_pokemon_param({id = &"togepi", level = 9})\n'
			+ 'ajouter_oeuf(&"porygon")\nstocker_pokemon(&"togepi", 10)'
		)
	)
	(
		assert_array(
			_world.party.all().map(
				func(made: WgPokemon) -> Array: return [made.species, made.level, made.egg_how]
			)
		)
		. is_equal(
			[
				[&"togepi", 7, &""],
				[&"porygon", 8, &""],
				[&"togepi", 9, &""],
				[&"porygon", 1, &"received"]
			]
		)
	)
	assert_array([_world.boxes.at(0, 0).species, _world.boxes.at(0, 0).level]).is_equal(
		[&"togepi", 10]
	)
	# Named on the naming screen, as `rename_pokemon` and `add_rename_pokemon`.
	for script: String in [
		"await renommer_pokemon(0, 4)", 'await ajouter_renommer_pokemon(&"porygon", 5, false, 3)'
	]:
		var done := [false]
		var run := func() -> void:
			await _world.run_script(script)
			done[0] = true
		run.call()
		var naming := _world.screens.top() as WgNamingScreen
		assert_int(naming.max_length).is_equal(4 if script.contains("renommer_pokemon(0") else 3)
		naming.confirm()
		await get_tree().process_frame
		assert_bool(done[0]).is_true()
	assert_array([_world.party.size(), _world.party.at(4).level]).is_equal([5, 5])
