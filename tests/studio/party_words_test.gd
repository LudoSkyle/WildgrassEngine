extends GdUnitTestSuite

# Studio's `$pokemon_party` words (feature 23): the party asked and changed by
# species, move and ability, the level limit, the money, the Repel, the steps.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioParty := preload("res://addons/wildgrass/studio/studio_party.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Pikachu (25) and Eevee (133), their abilities Static (9) and Run Away
## (50); the moves they learn, Thunderbolt (85) by TM to Pikachu only.
func _party_data() -> void:
	for spec: Array in [[&"pikachu", 25, &"static"], [&"eevee", 133, &"run_away"]]:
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
		form.abilities.assign([spec[2], spec[2], spec[2]])
		var learnt: Array = [{"move": &"tackle", "how": &"level", "level": 1}]
		if spec[0] == &"pikachu":
			learnt.append({"move": &"thunderbolt", "how": &"tech"})
		form.moves.assign(learnt)
		species.forms.append(form)
		_world.species.register(species)
	for spec: Array in [[&"tackle", 33], [&"thunderbolt", 85]]:
		var move := WgMove.new()
		move.id = spec[0]
		move.number = spec[1]
		move.pp = 20
		_world.moves.register(move)
	for spec: Array in [[&"static", 9], [&"run_away", 50]]:
		var ability := WgAbility.new()
		ability.id = spec[0]
		ability.number = spec[1]
		_world.abilities.register(ability)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	_world.pokemon.reset()


## Each of `asked`'s scripts, what it holds to.
func _answers(asked: Dictionary) -> Dictionary:
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	return found


func _add(species: StringName, level: int) -> WgPokemon:
	var made := _world.pokemon.make(species, level)
	_world.party.add(made)
	return made


func _species() -> Array[StringName]:
	var found: Array[StringName] = []
	for pokemon in _world.party.all():
		found.append(pokemon.species)
	return found


func test_an_empty_party_is_dead_its_highest_level_0_its_first_alive_none() -> void:
	_party_data()
	var asked := {
		"pokemon_party.dead() and not pokemon_party.alive()": true,
		"pokemon_party.max_level() == 0": true,
		"pokemon_party.first_pokemon_alive_index() == null": true,
		"pokemon_party.specific_alive(25)": false,
	}
	assert_dict(_answers(asked)).is_equal(asked)


func test_the_party_alive_or_dead_its_first_alive_and_a_species_alive() -> void:
	_party_data()
	var pikachu := _add(&"pikachu", 12)
	_add(&"eevee", 30).set_hp(0)
	var egg := _add(&"eevee", 5)
	egg.steps_left = 10
	var asked := {
		"pokemon_party.alive() and not pokemon_party.dead()": true,
		"pokemon_party.first_pokemon_alive_index() == 0": true,
		"pokemon_party.max_level() == 30": true,
		"pokemon_party.specific_alive(25)": true,
		'pokemon_party.specific_alive(&"pikachu")': true,
		"pokemon_party.specific_alive(133)": false,
		"pokemon_party.specific_alive(25, func(p): return p.level == 12)": true,
		"pokemon_party.specific_alive(25, func(p): return p.level == 11)": false,
		"pokemon_party.specific_alive(null, func(p): return p.level == 12)": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	# None able to fight, an egg left: dead.
	pikachu.set_hp(0)
	var dead := {
		"pokemon_party.dead()": true,
		"pokemon_party.first_pokemon_alive_index() == null": true,
	}
	assert_dict(_answers(dead)).is_equal(dead)
	# The first alive past the first.
	_world.party.at(1).heal()
	assert_bool(_world.holds("pokemon_party.first_pokemon_alive_index() == 1", null)).is_true()


func test_remove_pokemon_by_index_by_species_one_or_all() -> void:
	_party_data()
	for species: StringName in [&"eevee", &"pikachu", &"eevee", &"pikachu"]:
		_add(species, 5)
	await _world.run_script("pokemon_party.remove_pokemon(0)")
	assert_array(_species()).is_equal([&"pikachu", &"eevee", &"pikachu"])
	await _world.run_script("pokemon_party.remove_pokemon(133, true)")
	assert_array(_species()).is_equal([&"pikachu", &"pikachu"])
	_add(&"eevee", 5)
	await _world.run_script('pokemon_party.remove_pokemon(&"pikachu", true, true)')
	assert_array(_species()).is_equal([&"eevee"])
	# A species' id is a species, not an index; none of it, nothing.
	_add(&"pikachu", 5)
	await _world.run_script('pokemon_party.remove_pokemon(&"eevee")')
	assert_array(_species()).is_equal([&"pikachu"])
	await _world.run_script("pokemon_party.remove_pokemon(133, true)")
	await _world.run_script("pokemon_party.remove_pokemon(7)")
	assert_array(_species()).is_equal([&"pikachu"])


func test_switch_pokemon_swaps_two_or_sends_one_last() -> void:
	_party_data()
	var pikachu := _add(&"pikachu", 5)
	var eevee := _add(&"eevee", 6)
	var third := _add(&"eevee", 7)
	await _world.run_script("pokemon_party.switch_pokemon(0, 2)")
	assert_array(_world.party.all()).is_equal([third, eevee, pikachu])
	# Past the end, as the reference's: the other goes last.
	await _world.run_script("pokemon_party.switch_pokemon(0, 9)")
	assert_array(_world.party.all()).is_equal([eevee, pikachu, third])
	await _world.run_script("pokemon_party.switch_pokemon(8, 1)")
	assert_array(_world.party.all()).is_equal([eevee, third, pikachu])
	await _world.run_script("pokemon_party.switch_pokemon(8, 9)")
	await _world.run_script("pokemon_party.switch_pokemon(-1, 0)")
	assert_array(_world.party.all()).is_equal([eevee, third, pikachu])


func test_a_species_index_and_a_pokemon_found_by_its_properties() -> void:
	_party_data()
	_add(&"pikachu", 12)
	_add(&"eevee", 10)
	var asked := {
		"pokemon_party.pokemon_index(25) is int and pokemon_party.pokemon_index(25) == 0": true,
		'pokemon_party.pokemon_index(&"eevee", 10) == 1': true,
		"pokemon_party.pokemon_index(133, 11) is bool": true,
		"pokemon_party.has_pokemon(133, null, null, null, true) == 1": true,
		"pokemon_party.contain_matching_pokemon(25)": true,
		'pokemon_party.find_pokemon({"db_symbol": &"eevee"}).level == 10': true,
		'pokemon_party.find_pokemon({"db_symbol": &"eevee", "level": 12}) == null': true,
		'pokemon_party.find_pokemon({"nothing_studio_has": 1}) == null': true,
		'pokemon_party.find_pokemon({}).db_symbol == &"pikachu"': true,
	}
	assert_dict(_answers(asked)).is_equal(asked)


func test_a_move_known_or_learnable_and_an_ability_by_id_or_number_with_their_index() -> void:
	_party_data()
	var eevee := _add(&"eevee", 10)
	var pikachu := _add(&"pikachu", 10)
	var asked := {
		'pokemon_party.has_ability(&"static")': true,
		"pokemon_party.has_ability(9, true) == 1": true,
		"pokemon_party.pokemon_ability_index(50) is int": true,
		"pokemon_party.pokemon_ability_index(50) == 0": true,
		"pokemon_party.has_ability(77)": false,
		'pokemon_party.has_ability(&"levitate", true) is bool': true,
		"pokemon_party.pokemon_skill_index(33) == 0": true,
		"pokemon_party.can_learn(85)": true,
		'pokemon_party.can_learn_index(&"thunderbolt") == 1': true,
		'pokemon_party.can_learn(&"tackle")': false,
		'pokemon_party.can_learn_or_learnt(&"tackle")': true,
		"pokemon_party.can_learn_or_learnt_index(85) == 1": true,
		'pokemon_party.can_learn_or_learnt(&"surf", true) is bool': true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	# Known already, a move is no longer learnt; an egg learns none.
	pikachu.learn(&"thunderbolt")
	eevee.steps_left = 3
	var after := {
		"pokemon_party.can_learn(85)": false,
		"pokemon_party.can_learn_or_learnt_index(85) == 1": true,
		"pokemon_party.can_learn_or_learnt_index(33) == 1": true,
	}
	assert_dict(_answers(after)).is_equal(after)
	# An ability no Pokémon has, nor a number none has.
	pikachu.ability = &""
	assert_bool(_world.holds("pokemon_party.has_ability(77)", null)).is_false()


func test_a_team_can_be_chosen_with_enough_pokemon_not_banned() -> void:
	_party_data()
	_add(&"pikachu", 5)
	_add(&"eevee", 5)
	_add(&"eevee", 5)
	_world.story.set_value(&"variable_6", 2)
	var asked := {
		"pokemon_party.has_enough_selectable_pokemon()": true,
		"pokemon_party.has_enough_selectable_pokemon([25])": true,
		'pokemon_party.has_enough_selectable_pokemon([&"eevee"])': false,
		"pokemon_party.contain_enough_selectable_pokemon([133, 25])": false,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	for wanted: int in [0, 3, 4]:
		_world.story.set_value(&"variable_6", wanted)
		assert_bool(_world.holds("pokemon_party.has_enough_selectable_pokemon()", null)).is_equal(
			wanted == 3
		)


func test_the_level_limit_money_repel_and_steps_are_the_engine_s() -> void:
	_party_data()
	_world.bag.add_money(500)
	_world.walkers.field_steps.steps = 42
	_world.encounters.repel_steps = 7
	var asked := {
		"pokemon_party.level_max_limit == 100": true,
		"pokemon_party.money == 500": true,
		"pokemon_party.steps == 42": true,
		"pokemon_party.repel_count == 7 and pokemon_party.get_repel_count() == 7": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	await _world.run_script("pokemon_party.level_max_limit = 50\npokemon_party.add_money(25)")
	assert_array([_world.pokemon.level_limit, _world.bag.money]).is_equal([50, 525])
	await _world.run_script("pokemon_party.lose_money(600)")
	assert_int(_world.bag.money).is_equal(0)
	await _world.run_script("pokemon_party.add_money(-5)\npokemon_party.money = 80")
	assert_int(_world.bag.money).is_equal(80)
	await _world.run_script("pokemon_party.lose_money(-20)")
	assert_int(_world.bag.money).is_equal(100)
	await _world.run_script("pokemon_party.set_repel_count(-150)")
	assert_int(_world.encounters.repel_steps).is_equal(150)
	await _world.run_script("pokemon_party.repel_count = 0")
	assert_int(_world.encounters.repel_steps).is_equal(0)


func test_the_words_answer_nothing_once_the_game_is_gone() -> void:
	var words := _StudioParty.new(null, null)
	words.money = 10
	words.repel_count = 3
	words.level_max_limit = 3
	words.remove_pokemon(&"eevee", true)
	words.switch_pokemon(0, 1)
	words.add_money(4)
	(
		assert_array(
			[
				words.money,
				words.repel_count,
				words.level_max_limit,
				words.steps,
				words.dead(),
				words.max_level(),
				words.has_ability(9),
				words.can_learn(85),
				words.find_pokemon({}),
				words.has_enough_selectable_pokemon(),
			]
		)
		. is_equal([0, 0, 0, 0, true, 0, false, false, null, false])
	)
