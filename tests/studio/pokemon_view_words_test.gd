extends GdUnitTestSuite

# Studio's words on one Pokémon (`PFM::Pokemon`, feature 23): its level and
# experience, its item, gender, nature and ability, its moves learnt, its
# ribbons, its evolution checked, its statuses, its effort and individual
# values.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_data()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Pikachu (25, Electric, half female), evolving into Raichu at level 30 or
## by a Thunder Stone into form 1, by trade with a Pichu into Pichu; Nidoran
## (male only), Magnemite (no gender, Electric and Steel), Raichu; four
## moves and Thunderbolt.
func _data() -> void:
	for row: Array in [
		[&"pikachu", 25, [&"electric"], 50.0],
		[&"raichu", 26, [&"electric"], 50.0],
		[&"pichu", 172, [&"electric"], 50.0],
		[&"nidoran_m", 32, [&"poison"], 0.0],
		[&"magnemite", 81, [&"electric", &"steel"], -1.0],
		[&"vulpix", 37, [&"fire"], 75.0],
		[&"snorunt", 361, [&"ice"], 50.0],
	]:
		var species := WgSpecies.new()
		species.id = row[0]
		species.number = row[1]
		for number in 2:
			var form := WgSpeciesForm.new()
			form.form = number
			form.types.assign(row[2])
			form.female_rate = row[3]
			form.abilities.assign([&"static", &"static", &"lightning_rod"])
			form.moves.assign([{"move": &"tackle", "how": &"level", "level": 1}])
			if row[0] == &"pikachu":
				(
					form
					. evolutions
					. assign(
						[
							{
								"species": &"raichu",
								"form": 1,
								"conditions": [{"type": &"stone", "value": "thunder_stone"}]
							},
							{
								"species": &"pichu",
								"form": 0,
								"conditions": [{"type": &"trade_with", "value": "pichu"}]
							},
							{
								"species": &"raichu",
								"form": 0,
								"conditions": [{"type": &"min_level", "value": 30}]
							},
						]
					)
				)
			species.forms.append(form)
		_world.species.register(species)
	for id: StringName in [&"tackle", &"growl", &"tail_whip", &"quick_attack", &"thunderbolt"]:
		var move := WgMove.new()
		move.id = id
		move.pp = 20
		_world.moves.register(move)
	for row: Array in [[&"hardy", 0], [&"modest", 15]]:
		var nature := WgNature.new()
		nature.id = row[0]
		nature.number = row[1]
		_world.natures.register(nature)
	_world.pokemon.reset()


## A Pikachu of `level` in the party, with its HP, no status, no EV.
func _pikachu(level := 10, species := &"pikachu") -> WgPokemon:
	var made := _world.pokemon.make(species, level, {"gender": WgPokemon.Gender.MALE})
	_world.party.add(made)
	return made


func _answers(asked: Dictionary) -> Dictionary:
	var found := {}
	for script: String in asked:
		found[script] = _world.holds(script, null)
	return found


func test_its_level_set_within_the_limit_and_its_experience_as_studio_s() -> void:
	var pikachu := _pikachu(10)
	var hp := pikachu.hp
	var tenth := WgExperience.total(pikachu.form_data().growth_rate, 10)
	var eleventh := WgExperience.total(pikachu.form_data().growth_rate, 11)
	var asked := {
		"actors.at(0).exp == %d" % tenth: true,
		"actors.at(0).exp_lvl == %d" % eleventh: true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	await _world.run_script("actors.at(0).level = 20")
	var twentieth := WgExperience.total(pikachu.form_data().growth_rate, 20)
	assert_array([pikachu.level, pikachu.experience, pikachu.hp]).is_equal([20, twentieth, hp])
	await _world.run_script("actors.at(0).level = 500")
	assert_int(pikachu.level).is_equal(100)
	await _world.run_script("actors.at(0).level = 0")
	assert_int(pikachu.level).is_equal(1)
	# Its experience set, its level stays; never below nothing.
	await _world.run_script("actors.at(0).exp = 5000")
	assert_array([pikachu.level, pikachu.experience]).is_equal([1, 5000])
	await _world.run_script("actors.at(0).exp = -3")
	assert_int(pikachu.experience).is_equal(0)


func test_level_up_gains_one_level_its_lost_hp_kept_none_at_the_limit() -> void:
	var pikachu := _pikachu(10)
	pikachu.set_hp(pikachu.max_hp() - 3)
	assert_bool(_world.holds("actors.at(0).level_up()", null)).is_true()
	assert_array([pikachu.level, pikachu.max_hp() - pikachu.hp]).is_equal([11, 3])
	_world.pokemon.level_limit = 11
	assert_bool(_world.holds("actors.at(0).level_up()", null)).is_false()
	assert_int(pikachu.level).is_equal(11)


func test_its_held_item_gender_nature_and_ability_read_and_set() -> void:
	var pikachu := _pikachu()
	var nidoran := _pikachu(5, &"nidoran_m")
	var magnemite := _pikachu(5, &"magnemite")
	await _world.run_script(
		(
			'actors.at(0).item_holding = &"light_ball"\nactors.at(0).nature_id = 15\n'
			+ 'actors.at(0).ability = &"lightning_rod"\nactors.at(0).gender = 2'
		)
	)
	assert_array([pikachu.held_item, pikachu.nature, pikachu.ability, pikachu.gender]).is_equal(
		[&"light_ball", 15, &"lightning_rod", WgPokemon.Gender.FEMALE]
	)
	var asked := {
		'actors.at(0).item_db_symbol == &"light_ball"': true,
		'actors.at(0).nature_db_symbol == &"modest"': true,
		'actors.at(0).ability_db_symbol == &"lightning_rod"': true,
		"actors.at(0).female() and not actors.at(0).male()": true,
		"actors.at(0).gender == 2": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	# As the reference's: a letter, a number out of range; the species' rate
	# winning.
	await _world.run_script('actors.at(0).gender = "M"')
	assert_int(pikachu.gender).is_equal(WgPokemon.Gender.MALE)
	await _world.run_script("actors.at(0).gender = 7")
	assert_int(pikachu.gender).is_equal(WgPokemon.Gender.FEMALE)
	await _world.run_script('actors.at(0).gender = "x"')
	assert_bool(_world.holds("actors.at(0).genderless()", null)).is_true()
	await _world.run_script("actors.at(1).gender = 2\nactors.at(2).gender = 1")
	assert_array([nidoran.gender, magnemite.gender]).is_equal(
		[WgPokemon.Gender.MALE, WgPokemon.Gender.NONE]
	)
	assert_bool(_world.holds("actors.at(1).male() and not actors.at(1).female()", null)).is_true()
	await _world.run_script('actors.at(0).item_holding = &""\nactors.at(0).nature_id = 99')
	var unknown := {
		'actors.at(0).item_holding == &""': true,
		'actors.at(0).nature_db_symbol == &""': true,
	}
	assert_dict(_answers(unknown)).is_equal(unknown)


func test_learn_skill_while_it_knows_fewer_than_four_and_skill_learnt() -> void:
	var pikachu := _pikachu()
	pikachu.moves.assign([WgMoveSlot.of(&"tackle", 20)])
	pikachu.learnt_moves.assign([&"tackle", &"growl"])
	var asked := {
		'actors.at(0).learn_skill(&"thunderbolt") == true': true,
		'actors.at(0).learn_skill(&"thunderbolt") == false': true,
		'actors.at(0).learn_skill(&"nothing_known") == false': true,
		'actors.at(0).skill_learnt(&"thunderbolt")': true,
		'actors.at(0).has_skill(&"growl")': false,
		'actors.at(0).skill_learnt(&"growl", false)': true,
		'actors.at(0).skill_learnt(&"surf", false)': false,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	pikachu.moves.append(WgMoveSlot.of(&"growl", 20))
	pikachu.moves.append(WgMoveSlot.of(&"tail_whip", 20))
	assert_bool(_world.holds('actors.at(0).learn_skill(&"quick_attack") == null', null)).is_true()
	assert_int(pikachu.moves.size()).is_equal(4)
	assert_bool(pikachu.knows(&"quick_attack")).is_false()
	# One it knows, four known: false.
	assert_bool(_world.holds('actors.at(0).learn_skill(&"growl") == false', null)).is_true()
	# An egg knows nothing.
	pikachu.steps_left = 3
	assert_bool(_world.holds('actors.at(0).skill_learnt(&"tackle")', null)).is_false()


func test_ribbons_given_once_taken_and_asked() -> void:
	var pikachu := _pikachu()
	await _world.run_script(
		'actors.at(0).add_ribbon(&"champion")\nactors.at(0).add_ribbon(&"champion")'
	)
	assert_array(pikachu.ribbons).is_equal([&"champion"])
	assert_bool(_world.holds('actors.at(0).ribbon(&"champion")', null)).is_true()
	await _world.run_script('actors.at(0).remove_ribbon(&"champion")')
	assert_bool(_world.holds('actors.at(0).ribbon(&"champion")', null)).is_false()


func test_evolve_check_answers_the_party_s_evolution_for_studio_s_reasons() -> void:
	var pikachu := _pikachu(10)
	_pikachu(5, &"pichu")
	var asked := {
		"actors.at(0).evolve_check() is bool": true,
		'actors.at(0).evolve_check(&"stone", &"thunder_stone") == [&"raichu", 1]': true,
		'actors.at(0).evolve_check(&"stone", &"fire_stone") is bool': true,
		'actors.at(0).evolve_check(&"tradeWith", actors.at(1)) == [&"pichu", 0]': true,
		'actors.at(0).evolve_check(&"trade") is bool': true,
		'actors.at(0).evolve_check(&"nothing_studio_has") is bool': true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	pikachu.set_level(30)
	assert_bool(_world.holds('actors.at(0).evolve_check() == [&"raichu", 0]', null)).is_true()
	pikachu.held_item = &"everstone"
	assert_bool(_world.holds('actors.at(0).evolve_check(&"level_up") is bool', null)).is_true()
	# A view with no party answers none.
	var alone := _StudioPokemon.new(pikachu, null)
	pikachu.held_item = &""
	assert_bool(alone.evolve_check() is bool).is_true()


func test_a_status_taken_with_none_or_forced_alive_only_and_asked() -> void:
	var pikachu := _pikachu()
	var none := (
		"actors.at(0).poisoned() or actors.at(0).paralyzed() or actors.at(0).burn()"
		+ " or actors.at(0).burnt() or actors.at(0).asleep() or actors.at(0).frozen()"
		+ " or actors.at(0).toxic() or actors.at(0).has_status()"
	)
	assert_bool(_world.holds(none, null)).is_false()
	var asked := {
		"actors.at(0).status_poison()": true,
		"actors.at(0).poisoned() and actors.at(0).has_status()": true,
		"actors.at(0).status_burn()": false,
		"actors.at(0).status_burn(true) and actors.at(0).burnt() and actors.at(0).burn()": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	pikachu.status_count = 4
	# Toxic is forced unless told not to, its count from 0.
	assert_bool(_world.holds("actors.at(0).status_toxic(false)", null)).is_false()
	assert_bool(_world.holds("actors.at(0).status_toxic()", null)).is_true()
	assert_array([pikachu.status, pikachu.status_count]).is_equal([&"toxic", 0])
	assert_bool(_world.holds("actors.at(0).toxic()", null)).is_true()
	var each := {
		"actors.at(0).status_paralyze(true) and actors.at(0).paralyzed()": true,
		"actors.at(0).status_frozen(true) and actors.at(0).frozen()": true,
		"actors.at(0).status_sleep(true, 3) and actors.at(0).asleep()": true,
	}
	assert_dict(_answers(each)).is_equal(each)
	assert_int(pikachu.status_count).is_equal(3)
	# Early Bird halves it; drawn, 2 to 5.
	pikachu.ability = &"early_bird"
	await _world.run_script("actors.at(0).status_sleep(true, 5)")
	assert_int(pikachu.status_count).is_equal(2)
	pikachu.ability = &"static"
	await _world.run_script("actors.at(0).status_sleep(true)")
	assert_int(pikachu.status_count).is_between(2, 5)
	# Cured, then fainted: no status taken.
	await _world.run_script("actors.at(0).cure()")
	assert_bool(_world.holds("actors.at(0).has_status()", null)).is_false()
	pikachu.set_hp(0)
	assert_bool(_world.holds("actors.at(0).status_poison(true)", null)).is_false()
	assert_that(pikachu.status).is_equal(&"")
	await _world.run_script('actors.at(0).status = &"burn"\nactors.at(0).status_count = 2')
	assert_array([pikachu.status, pikachu.status_count]).is_equal([&"burn", 2])
	assert_bool(_world.holds("actors.at(0).dead() and not actors.at(0).alive()", null)).is_true()
	await _world.run_script("actors.at(0).fully_heal()")
	assert_array([pikachu.status, pikachu.hp]).is_equal([&"", pikachu.max_hp()])


func test_whether_a_status_could_be_taken_by_its_types() -> void:
	_pikachu()
	_pikachu(5, &"magnemite")
	_pikachu(5, &"nidoran_m")
	_pikachu(5, &"vulpix")
	_pikachu(5, &"snorunt")
	var asked := {
		"actors.at(0).can_be_poisoned()": true,
		"actors.at(1).can_be_poisoned()": false,
		"actors.at(2).can_be_poisoned()": false,
		"actors.at(0).can_be_paralyzed()": false,
		"actors.at(2).can_be_paralyzed()": true,
		"actors.at(3).can_be_burn()": false,
		"actors.at(0).can_be_burn()": true,
		"actors.at(0).can_be_asleep()": true,
		"actors.at(4).can_be_frozen()": true,
		"actors.at(4).can_be_frozen(6)": false,
		"actors.at(0).can_be_frozen(6)": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	_world.party.at(0).status = &"sleep"
	var asleep := {
		"actors.at(0).can_be_poisoned()": false,
		"actors.at(0).can_be_burn()": false,
		"actors.at(0).can_be_asleep()": false,
		"actors.at(0).can_be_frozen()": false,
	}
	assert_dict(_answers(asleep)).is_equal(asleep)


func test_its_effort_and_individual_values_by_studio_s_names() -> void:
	var pikachu := _pikachu()
	pikachu.evs.clear()
	pikachu.ivs.clear()
	await _world.run_script(
		(
			"var p = actors.at(0)\np.ev_hp = 1\np.ev_atk = 2\np.ev_dfe = 3\np.ev_spd = 4\n"
			+ "p.ev_ats = 5\np.ev_dfs = 6\np.iv_hp = 31\np.iv_atk = 30\np.iv_dfe = 29\n"
			+ "p.iv_spd = 28\np.iv_ats = 27\np.iv_dfs = 26"
		)
	)
	assert_dict(pikachu.evs).is_equal(
		{
			&"hp": 1,
			&"attack": 2,
			&"defense": 3,
			&"speed": 4,
			&"special_attack": 5,
			&"special_defense": 6
		}
	)
	assert_dict(pikachu.ivs).is_equal(
		{
			&"hp": 31,
			&"attack": 30,
			&"defense": 29,
			&"speed": 28,
			&"special_attack": 27,
			&"special_defense": 26
		}
	)
	var asked := {
		(
			"actors.at(0).ev_hp + actors.at(0).ev_atk * 10 + actors.at(0).ev_dfe * 100"
			+ " + actors.at(0).ev_spd * 1000 + actors.at(0).ev_ats * 10000"
			+ " + actors.at(0).ev_dfs * 100000 == 654321"
		):
		true,
		(
			"[actors.at(0).iv_hp, actors.at(0).iv_atk, actors.at(0).iv_dfe, actors.at(0).iv_spd,"
			+ " actors.at(0).iv_ats, actors.at(0).iv_dfs] == [31, 30, 29, 28, 27, 26]"
		):
		true,
		"actors.at(0).total_ev == 21": true,
	}
	assert_dict(_answers(asked)).is_equal(asked)
	pikachu.evs.clear()
	(
		assert_bool(_world.holds("actors.at(0).total_ev == 0 and actors.at(0).ev_dfs == 0", null))
		. is_true()
	)
