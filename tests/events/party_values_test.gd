extends GdUnitTestSuite

# RPG Maker's values of the game and of the party read by an event (feature
# 21, lot 13): the party's size, the steps, the saves; a party Pokémon's
# level, HP, stats and friendship; a condition on one of them.

const World := preload("res://tests/support/walking_world.gd")
const Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(8, 8))
	var pikachu := WgSpecies.new()
	pikachu.id = &"pikachu"
	pikachu.name = "Pikachu"
	var form := WgSpeciesForm.new()
	form.base_stats = {
		&"hp": 35,
		&"attack": 100,
		&"defense": 20,
		&"speed": 150,
		&"special_attack": 60,
		&"special_defense": 250,
	}
	pikachu.forms.append(form)
	_world.species.register(pikachu)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _run(command: WgEventCommand) -> Run:
	var run := Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	command.run(run)
	return run


func _game(which: WgEventSetVariables.Game) -> int:
	var read := WgEventSetVariables.new()
	read.operand = WgEventSetVariables.Operand.GAME
	read.game_value = which
	_run(read)
	return int(_world.story.value(&"variable_1"))


func _of(index: int, which: WgEventSetVariables.Stat) -> int:
	var read := WgEventSetVariables.new()
	read.first = 2
	read.last = 2
	read.operand = WgEventSetVariables.Operand.POKEMON
	read.value = index
	read.pokemon_value = which
	_world.story.set_value(&"variable_2", -7)
	_run(read)
	return int(_world.story.value(&"variable_2"))


func _holds(index: int, check: WgEventIf.Check, what: StringName = &"") -> bool:
	var test := WgEventIf.new()
	test.kind = WgEventIf.Kind.POKEMON
	test.number = index
	test.check = check
	test.what = what
	return test.holds(_run(WgEventComment.new()))


func _pikachu(level: int) -> WgPokemon:
	var made := _world.pokemon.make(&"pikachu", level)
	_world.party.add(made)
	return made


func test_the_party_s_size_and_the_steps_are_read() -> void:
	var game := WgEventSetVariables.Game
	assert_array([_game(game.PARTY_SIZE), _game(game.STEPS)]).is_equal([0, 0])
	_pikachu(5)
	_pikachu(7)
	_world.events.walkers.field_steps.steps = 1234
	assert_array([_game(game.PARTY_SIZE), _game(game.STEPS)]).is_equal([2, 1234])
	assert_array(_world.logged).is_empty()


func test_without_a_party_or_its_steps_they_read_0_nothing_logged() -> void:
	_pikachu(5)
	_world.events.walkers.field_steps.steps = 9
	_world.events.party = null
	_world.events.walkers.field_steps = null
	var game := WgEventSetVariables.Game
	assert_array([_game(game.PARTY_SIZE), _game(game.STEPS)]).is_equal([0, 0])
	assert_array(_world.logged).is_empty()


func test_the_saves_are_counted_by_every_write_kept_in_the_file_back_with_a_load() -> void:
	var save := _world.save
	var saves := WgEventSetVariables.Game.SAVE_COUNT
	assert_int(_game(saves)).is_equal(0)
	assert_bool(save.write(1)).is_true()
	assert_array([_game(saves), int(_file(1)["writes"])]).is_equal([1, 1])
	assert_bool(save.write(1)).is_true()
	assert_bool(save.write_quietly(1)).is_true()
	save.finish_writing()
	assert_array([_game(saves), int(_file(1)["writes"])]).is_equal([3, 3])
	# Refused, nothing written: not counted.
	save.refused_now = func() -> bool: return true
	assert_bool(save.write(1)).is_false()
	assert_bool(save.write_quietly(1)).is_false()
	save.refused_now = func() -> bool: return false
	assert_int(_game(saves)).is_equal(3)
	save.new_game(2)
	assert_int(_game(saves)).is_equal(0)
	await save.load_game(1)
	assert_int(_game(saves)).is_equal(3)
	save.reset()
	assert_int(_game(saves)).is_equal(0)


func test_a_game_written_before_the_count_loads_with_none_counted() -> void:
	var save := _world.save
	save.write(1)
	save.write(1)
	var game := _file(1)
	game.erase("writes")
	_world.sandbox.write(save.path_of(1).trim_prefix(_world.sandbox.root), JSON.stringify(game))
	await save.load_game(1)
	assert_int(_game(WgEventSetVariables.Game.SAVE_COUNT)).is_equal(0)
	# A count below 0 or not a number: none.
	for wrong: Variant in [-4, [5]]:
		save.write(1)
		game["writes"] = wrong
		_world.sandbox.write(save.path_of(1).trim_prefix(_world.sandbox.root), JSON.stringify(game))
		await save.load_game(1)
		assert_int(_game(WgEventSetVariables.Game.SAVE_COUNT)).is_equal(0)


func _file(slot: int) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(slot)))


func test_a_party_pokemon_s_values_are_read_at_its_index() -> void:
	_pikachu(5)
	var second := _pikachu(50)
	second.experience = 2300
	second.friendship = 140
	second.set_hp(17)
	var stat := WgEventSetVariables.Stat
	var read: Array[int] = []
	for which: WgEventSetVariables.Stat in stat.values():
		read.append(_of(1, which))
	(
		assert_array(read)
		. is_equal(
			[
				50,
				2300,
				17,
				second.max_hp(),
				140,
				second.stat(&"attack"),
				second.stat(&"defense"),
				second.stat(&"speed"),
				second.stat(&"special_attack"),
				second.stat(&"special_defense"),
			]
		)
	)
	# Far apart, whatever the nature and IVs: none read for another.
	var stats := read.slice(5)
	for value: int in stats:
		assert_int(stats.count(value)).is_equal(1)
	assert_int(_of(0, stat.LEVEL)).is_equal(5)


func test_no_pokemon_at_the_index_or_no_party_reads_0() -> void:
	_pikachu(5)
	var stat := WgEventSetVariables.Stat
	assert_array([_of(1, stat.LEVEL), _of(-1, stat.LEVEL)]).is_equal([0, 0])
	_world.events.party = null
	assert_int(_of(0, stat.LEVEL)).is_equal(0)
	assert_array(_world.logged).is_empty()


func test_a_condition_on_a_party_pokemon_checks_it_at_its_index() -> void:
	_pikachu(5)
	var second := _pikachu(12)
	second.nickname = "Sparky"
	second.held_item = &"potion"
	second.ability = &"static"
	second.status = &"poison"
	second.moves = [WgMoveSlot.of(&"thunder_shock", 30)]
	var check := WgEventIf.Check
	(
		assert_array(
			[
				_holds(1, check.ALIVE),
				_holds(1, check.NAMED, &"Sparky"),
				_holds(0, check.NAMED, &"Pikachu"),
				_holds(1, check.KNOWS, &"thunder_shock"),
				_holds(1, check.HOLDS, &"potion"),
				_holds(1, check.ABILITY, &"static"),
				_holds(1, check.STATUS, &"poison"),
				_holds(0, check.STATUS, &""),
			]
		)
		. is_equal([true, true, true, true, true, true, true, true])
	)
	(
		assert_array(
			[
				_holds(1, check.NAMED, &"Pikachu"),
				_holds(1, check.KNOWS, &"tackle"),
				_holds(0, check.HOLDS, &"potion"),
				_holds(0, check.ABILITY, &"static"),
				_holds(1, check.STATUS, &""),
				_holds(2, check.ALIVE),
				_holds(-1, check.ALIVE),
			]
		)
		. is_equal([false, false, false, false, false, false, false])
	)
	second.set_hp(0)
	assert_bool(_holds(1, check.ALIVE)).is_false()
	# An egg is not alive and knows no move, as the reference's.
	var egg := _pikachu(5)
	egg.moves = [WgMoveSlot.of(&"thunder_shock", 30)]
	_world.pokemon.make_egg(egg)
	(
		assert_array([egg.hp > 0, _holds(2, check.ALIVE), _holds(2, check.KNOWS, &"thunder_shock")])
		. is_equal([true, false, false])
	)
	_world.events.party = null
	assert_bool(_holds(0, check.ALIVE)).is_false()
	assert_array(_world.logged).is_empty()
