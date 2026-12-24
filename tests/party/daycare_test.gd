extends GdUnitTestSuite

# The day care: two Pokémon a day care, their price, their experience step
# by step, the chance of an egg, the egg made as it is laid and what it is
# passed down, the save, and the player's steps that count.

const World := preload("res://tests/support/battle_world.gd")
const Generation := preload("res://tests/support/generation.gd")
const FEMALE := WgPokemon.Gender.FEMALE
const MALE := WgPokemon.Gender.MALE
const NONE := WgPokemon.Gender.NONE

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var levelled := [
		{"move": &"tackle", "how": &"level", "level": 1},
		{"move": &"slash", "how": &"level", "level": 20},
	]
	_species(
		&"mama", [1], 50.0, &"babymon", levelled + [{"move": &"tackle", "how": &"tm", "level": 20}]
	)
	_species(&"papa", [1], 50.0, &"babymon", levelled)
	_species(
		&"babymon",
		[15],
		50.0,
		&"",
		levelled + [{"move": &"quick_attack", "how": &"egg", "level": 0}],
		[&"b_one", &"b_two", &"b_hidden"],
		30
	)
	_species(&"ditto", [13], -1.0)
	_species(&"blob", [1], -1.0)
	_species(&"legend", [15])
	_species(&"birdy", [2])
	_species(&"odd", [1, 15])
	_species(&"lost", [1], 50.0, &"nowhere")
	_species(&"nidoranf", [1], 100.0)
	_species(&"nidoranm", [1], 0.0)
	_species(&"miltank", [1], 100.0)
	_species(&"tauros", [1], 0.0)
	_species(&"marill", [1])
	_species(&"azurill", [15])
	_species(&"manaphy", [1], -1.0)
	_species(&"phione", [1], -1.0)
	_species(&"pikachu", [1], 50.0, &"pichu")
	_species(&"pichu", [15])
	var babymon: WgSpeciesForm = _world.species.find(&"babymon").forms[0]
	babymon.held_items.assign([{"item": &"oran_berry", "chance": 100}])
	var charm := WgItem.new()
	charm.id = &"oval_charm"
	_world.items.register(charm)
	var move := WgMove.new()
	move.id = &"volt_tackle"
	move.pp = 15
	_world.moves.register(move)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _species(
	id: StringName,
	groups: Array,
	female_rate := 50.0,
	baby: StringName = &"",
	moves: Array = [],
	abilities: Array = [&"one", &"two", &"hidden"],
	hatch := 20
) -> void:
	var made := WgSpecies.new()
	made.id = id
	made.name = String(id).capitalize()
	var form := WgSpeciesForm.new()
	form.types.assign([&"normal"])
	for stat in WgPokemon.STATS:
		form.base_stats[stat] = 100
	form.female_rate = female_rate
	form.egg_groups.assign(groups)
	form.baby = baby if not baby.is_empty() else id
	form.hatch_steps = hatch
	form.abilities.assign(abilities)
	form.moves.assign(moves)
	made.forms.append(form)
	_world.species.register(made)


func _daycare() -> WgDaycareService:
	return _world.services.daycare


## A parent at level 30 of `gender`, its trainer 1 unless `more` says.
func _parent(
	species: StringName, gender: WgPokemon.Gender, known: Array = [&"tackle"], more := {}
) -> WgPokemon:
	var options := {"gender": gender, "trainer_id": 1}
	options.merge(more, true)
	return _world.make(species, known, 30, options)


## Day care `id` holding `first` and `second`: its chance of an egg.
func _rate(first: WgPokemon, second: WgPokemon, id := 0) -> int:
	_daycare().store(id, first)
	_daycare().store(id, second)
	return _daycare().egg_rate(id)


## The egg `first` and `second` lay in a new day care, its chance made
## sure.
func _egg(first: WgPokemon, second: WgPokemon) -> WgPokemon:
	var daycare := _daycare()
	daycare.reset()
	daycare.store(0, first)
	daycare.store(0, second)
	if daycare.egg_rate(0) == 0:
		return null
	daycare._daycares[0]["rate"] = 100
	daycare.steps = WgDaycareService.STEPS_PER_TRY - 1
	daycare.step(true)
	return daycare.take_egg(0)


## The eggs of `count` lays of `first` and `second`, each drawn on seed.
func _eggs(first: WgPokemon, second: WgPokemon, count: int) -> Array[WgPokemon]:
	var eggs: Array[WgPokemon] = []
	for seed in count:
		_world.pokemon.random.seed = seed
		eggs.append(_egg(first, second))
	return eggs


func test_a_day_care_takes_two_then_is_full_one_never_used_is_empty_with_no_chance() -> void:
	var daycare := _daycare()
	assert_bool(daycare.is_empty(5)).is_true()
	assert_bool(daycare.is_full(5)).is_false()
	assert_int(daycare.egg_rate(5)).is_equal(0)
	assert_bool(daycare.has_egg(5)).is_false()
	assert_object(daycare.take_egg(5)).is_null()
	assert_object(daycare.withdraw(5, 0)).is_null()
	assert_int(daycare.price(5, 0)).is_equal(0)
	assert_bool(daycare.store(5, null)).is_false()
	var mother := _parent(&"mama", FEMALE)
	var father := _parent(&"mama", MALE)
	assert_bool(daycare.store(5, mother)).is_true()
	assert_array([daycare.is_empty(5), daycare.is_full(5)]).is_equal([false, false])
	assert_bool(daycare.store(5, father)).is_true()
	assert_bool(daycare.is_full(5)).is_true()
	assert_bool(daycare.store(5, _parent(&"mama", MALE))).is_false()
	assert_object(daycare.pokemon_at(5, 1)).is_same(father)
	assert_object(daycare.pokemon_at(5, 2)).is_null()
	assert_object(daycare.pokemon_at(5, -1)).is_null()
	assert_bool(daycare.is_empty(6)).is_true()


func test_taking_one_back_costs_100_by_level_gained_plus_one_the_other_moving_up() -> void:
	var daycare := _daycare()
	var mother := _parent(&"mama", FEMALE)
	var father := _world.make(&"mama", [&"tackle"], 25, {"gender": MALE, "trainer_id": 1})
	daycare.store(0, mother)
	daycare.store(0, father)
	mother.level = 33
	assert_array([daycare.price(0, 0), daycare.price(0, 1), daycare.price(0, 2)]).is_equal(
		[400, 100, 0]
	)
	assert_int(daycare.egg_rate(0)).is_equal(50)
	assert_object(daycare.withdraw(0, 0)).is_same(mother)
	assert_object(daycare.pokemon_at(0, 0)).is_same(father)
	assert_int(daycare.price(0, 0)).is_equal(100)
	assert_int(daycare.egg_rate(0)).is_equal(0)
	assert_bool(daycare.is_full(0)).is_false()


func test_the_chance_of_an_egg_goes_by_species_trainer_and_the_oval_charm() -> void:
	var cases := [
		[&"mama", 2, 70, 88],
		[&"mama", 1, 50, 80],
		[&"papa", 2, 50, 80],
		[&"papa", 1, 20, 40],
	]
	for charm in 2:
		_daycare().reset()
		if charm == 1:
			assert_bool(_world.bag.add(&"oval_charm")).is_true()
		for at in cases.size():
			var case: Array = cases[at]
			var father := _parent(case[0], MALE, [&"tackle"], {"trainer_id": case[1]})
			(
				assert_int(_rate(_parent(&"mama", FEMALE), father, at))
				. override_failure_message("%s %s" % [case, charm])
				. is_equal(case[2 + charm])
			)
		# Ditto is another species, of the mother's trainer or not.
		var ditto := _parent(&"ditto", NONE, [&"tackle"], {"trainer_id": 2})
		assert_int(_rate(ditto, _parent(&"mama", FEMALE), 9)).is_equal([50, 80][charm])
		ditto = _parent(&"ditto", NONE)
		assert_int(_rate(_parent(&"blob", NONE), ditto, 10)).is_equal([20, 40][charm])


func test_no_egg_from_one_gender_one_of_none_without_ditto_two_dittos_or_no_shared_group() -> void:
	var pairs := [
		[_parent(&"mama", FEMALE), _parent(&"mama", FEMALE)],
		[_parent(&"mama", MALE), _parent(&"papa", MALE)],
		[_parent(&"blob", NONE), _parent(&"blob", NONE)],
		[_parent(&"papa", MALE), _parent(&"blob", NONE)],
		[_parent(&"blob", NONE), _parent(&"mama", FEMALE)],
		[_parent(&"ditto", NONE), _parent(&"ditto", NONE)],
		[_parent(&"legend", FEMALE), _parent(&"papa", MALE)],
		[_parent(&"ditto", NONE), _parent(&"legend", MALE)],
		[_parent(&"birdy", MALE), _parent(&"mama", FEMALE)],
		[_parent(&"manaphy", NONE), _parent(&"phione", NONE)],
		[_parent(&"odd", MALE), _parent(&"mama", FEMALE)],
		[_parent(&"lost", MALE), _parent(&"lost", FEMALE)],
	]
	for at in pairs.size():
		var pair: Array = pairs[at]
		assert_int(_rate(pair[0], pair[1], at)).override_failure_message("pair %d" % at).is_equal(0)
	# Of no shared group, with Ditto, of the same trainer.
	assert_int(_rate(_parent(&"birdy", MALE), _parent(&"ditto", NONE), 20)).is_equal(20)


func test_each_step_raises_them_one_point_a_level_teaching_its_moves_unsaid() -> void:
	var daycare := _daycare()
	var known := [&"quick_attack", &"ember", &"water_gun", &"thunder_shock"]
	var grower := _world.make(&"mama", known, 19, {"gender": FEMALE})
	grower.experience = WgExperience.total(0, 20) - 2
	var topped := _world.make(&"mama", known, 30, {"gender": MALE})
	_world.pokemon.level_limit = 30
	topped.experience = WgExperience.total(0, 30)
	daycare.store(0, grower)
	daycare.store(1, topped)
	daycare.step(false)
	assert_array([grower.level, grower.experience]).is_equal([19, WgExperience.total(0, 20) - 1])
	daycare.step(false)
	assert_array([grower.level, grower.experience]).is_equal([20, WgExperience.total(0, 20)])
	var moves := grower.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move)
	assert_array(moves).is_equal([&"ember", &"water_gun", &"thunder_shock", &"slash"])
	assert_array([topped.level, topped.experience]).is_equal([30, WgExperience.total(0, 30)])
	assert_bool(_world.screens.stack().is_empty()).is_true()


func test_a_counted_step_adds_up_and_each_move_on_a_256th_tries_to_lay() -> void:
	var daycare := _daycare()
	daycare.store(0, _parent(&"mama", FEMALE))
	daycare.store(0, _parent(&"mama", MALE))
	daycare._daycares[0]["rate"] = 100
	daycare.steps = 1
	for each in 254:
		daycare.step(true)
	daycare.step(false)
	assert_array([daycare.steps, daycare.has_egg(0)]).is_equal([255, false])
	daycare.step(true)
	assert_array([daycare.steps, daycare.has_egg(0)]).is_equal([256, true])
	var waiting: WgPokemon = daycare._daycares[0]["egg"]
	daycare.step(false)
	assert_object(daycare._daycares[0]["egg"]).is_same(waiting)
	var egg := daycare.take_egg(0)
	assert_bool(egg.is_egg()).is_true()
	# The count stays on 256 while the steps do not count: each tries.
	daycare._daycares[0]["rate"] = 100
	daycare.step(false)
	assert_bool(daycare.has_egg(0)).is_true()
	assert_object(daycare.take_egg(0)).is_not_same(egg)
	# A lone Pokémon lays nothing.
	daycare.withdraw(0, 1)
	daycare.step(false)
	assert_bool(daycare.has_egg(0)).is_false()


func test_no_egg_in_a_thousand_tries_at_a_chance_of_0() -> void:
	var daycare := _daycare()
	daycare.store(0, _parent(&"mama", FEMALE))
	daycare.store(0, _parent(&"mama", MALE))
	daycare._daycares[0]["rate"] = 0
	daycare.steps = 256
	for each in 1000:
		daycare.step(false)
	assert_bool(daycare.has_egg(0)).is_false()


func test_the_egg_is_the_mother_s_baby_at_level_1_holding_nothing_hatching_in_its_steps() -> void:
	var mother := _parent(&"mama", FEMALE, [&"tackle"], {"held_item": &"everstone"})
	var egg := _egg(mother, _parent(&"birdy", MALE))
	assert_object(egg).is_null()
	egg = _egg(mother, _parent(&"papa", MALE))
	assert_array([egg.species, egg.level, egg.is_egg(), egg.steps_left]).is_equal(
		[&"babymon", 1, true, 30]
	)
	# Its species' wild item, held always, is not; received, for its memo.
	assert_array([egg.held_item, egg.hp, egg.egg_how]).is_equal([&"", egg.max_hp(), &"received"])
	assert_bool(_daycare().has_egg(0)).is_false()
	# Ditto's partner, of either gender, is the mother.
	assert_str(_egg(_parent(&"ditto", NONE), _parent(&"pikachu", MALE)).species).is_equal("pichu")


func test_phione_with_ditto_nidoran_and_volbeat_drawn_not_miltank_an_incense_s_baby() -> void:
	var ditto := _parent(&"ditto", NONE)
	assert_str(_egg(_parent(&"manaphy", NONE), ditto).species).is_equal("phione")
	var drawn := {}
	var cow := {}
	for egg in _eggs(_parent(&"nidoranf", FEMALE), _parent(&"nidoranm", MALE), 30):
		drawn[egg.species] = true
	for egg in _eggs(_parent(&"tauros", MALE), _parent(&"miltank", FEMALE), 30):
		cow[egg.species] = true
	assert_array(drawn.keys()).contains_exactly_in_any_order([&"nidoranf", &"nidoranm"])
	# In one day care, drawn again after each egg taken.
	var daycare := _daycare()
	daycare.reset()
	daycare.store(0, _parent(&"nidoranf", FEMALE))
	daycare.store(0, _parent(&"nidoranm", MALE))
	drawn.clear()
	for each in 30:
		daycare._daycares[0]["rate"] = 100
		daycare.steps = WgDaycareService.STEPS_PER_TRY - 1
		daycare.step(true)
		drawn[daycare.take_egg(0).species] = true
	assert_array(drawn.keys()).contains_exactly_in_any_order([&"nidoranf", &"nidoranm"])
	assert_array(cow.keys()).is_equal([&"miltank"])
	var incense := {"held_item": &"sea_incense"}
	var marill := _parent(&"marill", FEMALE)
	assert_str(_egg(marill, _parent(&"marill", MALE, [&"tackle"], incense)).species).is_equal(
		"azurill"
	)
	assert_str(_egg(_parent(&"marill", FEMALE, [&"tackle"], incense), ditto).species).is_equal(
		"azurill"
	)
	assert_str(_egg(marill, _parent(&"marill", MALE)).species).is_equal("marill")


func test_the_egg_comes_in_the_mother_s_ball_of_one_species_either_s_not_a_master_ball() -> void:
	var mother := _parent(&"mama", FEMALE, [&"tackle"], {"ball": &"ultra_ball"})
	var balls := {}
	for egg in _eggs(mother, _parent(&"papa", MALE, [&"tackle"], {"ball": &"great_ball"}), 20):
		balls[egg.ball] = true
	assert_array(balls.keys()).is_equal([&"ultra_ball"])
	balls.clear()
	for egg in _eggs(mother, _parent(&"mama", MALE, [&"tackle"], {"ball": &"great_ball"}), 30):
		balls[egg.ball] = true
	assert_array(balls.keys()).contains_exactly_in_any_order([&"ultra_ball", &"great_ball"])
	var ditto := _parent(&"ditto", NONE, [&"tackle"], {"ball": &"quick_ball"})
	var male := _parent(&"papa", MALE, [&"tackle"], {"ball": &"dive_ball"})
	assert_str(_egg(ditto, male).ball).is_equal("dive_ball")
	for ball: StringName in [&"master_ball", &"cherish_ball", &"strange_ball"]:
		var kept := _parent(&"mama", FEMALE, [&"tackle"], {"ball": ball})
		assert_str(_egg(kept, _parent(&"papa", MALE)).ball).is_equal("poke_ball")


func test_an_everstone_passes_its_holder_s_nature_one_of_two_drawn() -> void:
	var stone := {"held_item": &"everstone"}
	var mother := _parent(&"mama", FEMALE)
	var father := _parent(&"papa", MALE)
	mother.nature = 3
	father.nature = 7
	var stone_mother := _parent(&"mama", FEMALE, [&"tackle"], stone)
	var stone_father := _parent(&"papa", MALE, [&"tackle"], stone)
	stone_mother.nature = 3
	stone_father.nature = 7
	for egg in _eggs(stone_mother, father, 10):
		assert_int(egg.nature).is_equal(3)
	for egg in _eggs(mother, stone_father, 10):
		assert_int(egg.nature).is_equal(7)
	var natures := {}
	for egg in _eggs(stone_mother, stone_father, 30):
		natures[egg.nature] = true
	assert_array(natures.keys()).contains_exactly_in_any_order([3, 7])
	# Without a stone, its own: the one nature of this game.
	for egg in _eggs(mother, father, 10):
		assert_int(egg.nature).is_equal(0)


## Else its slot is drawn as made: the first 49 in 100, the hidden 2.
func test_the_mother_s_ability_slot_passes_8_in_10_its_hidden_one_6() -> void:
	var father := _parent(&"papa", MALE)
	for case: Array in [[&"one", 0, 89.8], [&"hidden", 2, 60.8], [&"elsewhere", -1, 0.0]]:
		var mother := _parent(&"mama", FEMALE)
		mother.ability = case[0]
		var passed := 0
		for egg in _eggs(mother, father, 400):
			if egg.ability_index == case[1]:
				passed += 1
				assert_str(egg.ability).is_equal(["b_one", "b_two", "b_hidden"][case[1]])
		assert_float(passed / 400.0).override_failure_message("%s: %d" % [case, passed]).is_between(
			case[2] / 100.0 - 0.05, case[2] / 100.0 + 0.05
		)
	# At a chance of 0, never passed: each egg's ability as made, as if the
	# mother's were not her species'.
	_daycare().hidden_ability_chance = 0
	var hidden := _parent(&"mama", FEMALE)
	hidden.ability = &"hidden"
	var elsewhere := _parent(&"mama", FEMALE)
	elsewhere.ability = &"elsewhere"
	var index := func(egg: WgPokemon) -> int: return egg.ability_index
	var made := _eggs(elsewhere, father, 300).map(index)
	assert_array(_eggs(hidden, father, 300).map(index)).is_equal(made)


func test_the_egg_knows_level_moves_both_parents_know_egg_moves_either_volt_tackle() -> void:
	var mother := _parent(&"mama", FEMALE, [&"tackle", &"slash"])
	var father := _parent(&"papa", MALE, [&"slash", &"quick_attack"])
	var moves := func(egg: WgPokemon) -> Array:
		return egg.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move)
	assert_array(moves.call(_egg(mother, father))).is_equal([&"tackle", &"slash", &"quick_attack"])
	var alone := _parent(&"papa", MALE, [&"tackle", &"quick_attack"])
	assert_array(moves.call(_egg(mother, alone))).is_equal([&"tackle", &"quick_attack"])
	assert_array(moves.call(_egg(mother, _parent(&"papa", MALE)))).is_equal([&"tackle"])
	# A level move the father alone knows, or Ditto knows but does not
	# learn by level: not passed. An egg move the mother alone knows: passed.
	var slasher := _parent(&"papa", MALE, [&"slash"])
	assert_array(moves.call(_egg(_parent(&"mama", FEMALE), slasher))).is_equal([&"tackle"])
	var ditto := _parent(&"ditto", NONE, [&"tackle", &"slash"])
	assert_array(moves.call(_egg(ditto, mother))).is_equal([&"tackle"])
	var quick := _parent(&"mama", FEMALE, [&"tackle", &"quick_attack"])
	assert_array(moves.call(_egg(quick, _parent(&"papa", MALE)))).is_equal(
		[&"tackle", &"quick_attack"]
	)
	var ball := {"held_item": &"light_ball"}
	var pikachu := _parent(&"pikachu", FEMALE, [&"tackle"], ball)
	assert_array(moves.call(_egg(pikachu, _parent(&"pikachu", MALE)))).is_equal([&"volt_tackle"])
	pikachu = _parent(&"pikachu", FEMALE)
	var light := _parent(&"pikachu", MALE, [&"tackle"], ball)
	assert_array(moves.call(_egg(pikachu, light))).is_equal([&"volt_tackle"])
	assert_array(moves.call(_egg(pikachu, _parent(&"pikachu", MALE)))).is_empty()
	# Another baby, a Light Ball held: none.
	var lit := _parent(&"mama", FEMALE, [&"tackle"], ball)
	assert_array(moves.call(_egg(lit, _parent(&"papa", MALE)))).is_equal([&"tackle"])


## How many of each stat `eggs` took from their parents (values 100 and
## 200, none drawn so), and the most one egg took.
static func _passed(eggs: Array[WgPokemon]) -> Dictionary:
	var counts := {}
	var most := 0
	for egg in eggs:
		var taken := 0
		for stat in WgPokemon.STATS:
			if egg.ivs[stat] in [100, 200]:
				counts[stat] = int(counts.get(stat, 0)) + 1
				taken += 1
		most = maxi(most, taken)
	counts["most"] = most
	return counts


func _valued(species: StringName, gender: WgPokemon.Gender, value: int, more := {}) -> WgPokemon:
	var made := _parent(species, gender, [&"tackle"], more)
	for stat in WgPokemon.STATS:
		made.ivs[stat] = value
	return made


func test_three_values_pass_hp_only_first_defense_not_last_five_with_a_destiny_knot() -> void:
	var mother := _valued(&"mama", FEMALE, 100)
	var counts := _passed(_eggs(mother, _valued(&"papa", MALE, 200), 600))
	assert_int(counts["most"]).is_equal(3)
	var values := {}
	for egg in _eggs(mother, _valued(&"papa", MALE, 200), 20):
		for stat in WgPokemon.STATS:
			values[egg.ivs[stat]] = true
	assert_bool(values.has(100) and values.has(200)).is_true()
	assert_float(counts["hp"] / 600.0).is_between(0.11, 0.23)
	assert_float(counts["defense"] / 600.0).is_between(0.26, 0.41)
	for stat: StringName in [&"attack", &"speed", &"special_attack", &"special_defense"]:
		assert_float(counts[stat] / 600.0).is_between(0.42, 0.58)
	var knot := _valued(&"papa", MALE, 200, {"held_item": &"destiny_knot"})
	for egg in _eggs(mother, knot, 30):
		var taken := WgPokemon.STATS.filter(
			func(stat: StringName) -> bool: return egg.ivs[stat] in [100, 200]
		)
		assert_int(taken.size()).is_equal(5)
	var both := {}
	for egg in _eggs(mother, knot, 30):
		both[egg.ivs[&"attack"]] = true
	assert_bool(both.has(100) and both.has(200)).is_true()


func test_a_power_item_passes_its_stat_one_of_two_when_both_hold_one() -> void:
	var weight := _valued(&"papa", MALE, 200, {"held_item": &"power_weight"})
	for egg in _eggs(_valued(&"mama", FEMALE, 100), weight, 30):
		assert_int(egg.ivs[&"hp"]).is_equal(200)
	var anklet := _valued(&"mama", FEMALE, 100, {"held_item": &"power_anklet"})
	var both := 0
	for egg in _eggs(anklet, weight, 100):
		var hp: bool = egg.ivs[&"hp"] == 200
		var speed: bool = egg.ivs[&"speed"] == 100
		assert_bool(hp or speed).is_true()
		both += int(hp and speed)
	assert_int(both).is_less(60)
	# The mother's drawn: her speed, the father's HP not passed by his item.
	var mothers := 0
	for egg in _eggs(anklet, weight, 100):
		mothers += int(egg.ivs[&"hp"] != 200)
	assert_int(mothers).is_greater(10)


func test_the_egg_is_made_as_it_is_laid_and_waits_once_a_parent_left() -> void:
	var daycare := _daycare()
	var mother := _parent(&"mama", FEMALE)
	var father := _parent(&"papa", MALE, [&"quick_attack"])
	daycare.store(0, mother)
	daycare.store(0, father)
	daycare._daycares[0]["rate"] = 100
	daycare.steps = 255
	daycare.step(true)
	father.forget(&"quick_attack")
	assert_object(daycare.withdraw(0, 1)).is_same(father)
	assert_bool(daycare.has_egg(0)).is_true()
	var egg := daycare.take_egg(0)
	assert_str(egg.species).is_equal("babymon")
	assert_bool(egg.knows(&"quick_attack")).is_true()
	assert_bool(daycare.has_egg(0)).is_false()
	assert_int(daycare.egg_rate(0)).is_equal(0)


func test_the_save_keeps_each_day_care_its_egg_and_the_steps() -> void:
	var daycare := _daycare()
	var mother := _parent(&"mama", FEMALE)
	daycare.store(3, mother)
	daycare.store(3, _parent(&"papa", MALE))
	mother.level = 32
	daycare._daycares[3]["rate"] = 100
	daycare.steps = 255
	daycare.step(true)
	var saved := daycare.state()
	daycare.reset()
	assert_array([daycare.is_empty(3), daycare.steps]).is_equal([true, 0])
	daycare.restore(saved)
	assert_int(daycare.steps).is_equal(256)
	assert_array([daycare.pokemon_at(3, 0).species, daycare.pokemon_at(3, 1).species]).is_equal(
		[&"mama", &"papa"]
	)
	assert_object(daycare.pokemon_at(3, 0).maker).is_not_null()
	assert_array([daycare.price(3, 0), daycare.egg_rate(3)]).is_equal([300, 100])
	assert_str(daycare.take_egg(3).species).is_equal("babymon")
	daycare._daycares[3]["rate"] = 50
	assert_dict(daycare.state()["daycares"]["3"]).contains_keys(["baby"])
	assert_str(str(daycare.state()["daycares"]["3"]["baby"])).is_equal("babymon")
	# A save without a day care, or with what is not one.
	daycare.restore({})
	assert_array([daycare.is_empty(3), daycare.steps]).is_equal([true, 0])
	daycare.restore(
		{
			"steps": 9,
			"daycares":
			{
				"x": {"pokemon": [mother.to_data()]},
				"4": "no",
				"5": {"pokemon": ["no", mother.to_data()], "levels": [7, 9]}
			}
		}
	)
	assert_int(daycare.steps).is_equal(9)
	assert_array([daycare.is_empty(0), daycare.is_empty(4)]).is_equal([true, true])
	assert_object(daycare.pokemon_at(5, 1)).is_null()
	assert_int(daycare.price(5, 0)).is_equal(100 * (32 - 9 + 1))
	assert_array([daycare.has_egg(5), daycare.egg_rate(5)]).is_equal([false, 0])
	assert_bool(_world.save.has_part(&"daycare")).is_true()


func test_the_player_s_walk_counts_not_a_jump_a_slide_a_script_nor_an_open_screen() -> void:
	var daycare := _daycare()
	var raised := _world.make(&"mama", [&"tackle"], 10)
	daycare.store(0, raised)
	var before := raised.experience
	_world.map()
	var player := _world.walker(Vector2i(2, 2))
	_world.maps.traveller = player
	var other := _world.walker(Vector2i(6, 6))
	player.step(Vector2i.RIGHT)
	player.advance(1.0)
	other.step(Vector2i.RIGHT)
	other.advance(1.0)
	assert_array([daycare.steps, raised.experience - before]).is_equal([1, 1])
	# A jump ends no step: nothing; a slide raises them, uncounted.
	player.jump_by(Vector2i.ZERO, 0.3)
	player.advance(1.0)
	assert_array([daycare.steps, raised.experience - before]).is_equal([1, 1])
	_world.walkers.traveller_moved(player, false)
	assert_array([daycare.steps, raised.experience - before]).is_equal([1, 2])
	_world.walkers.traveller_moved(player, true)
	assert_int(daycare.steps).is_equal(2)
	# Walked by a script, or while one runs: not counted.
	_world.walkers.drive(player, func(_walker: WgWalker, _delta: float) -> void: pass)
	_world.walkers.traveller_moved(player, true)
	_world.walkers.undrive(player)
	_world.events.main.setup([WgEventCommand.new()] as Array[WgEventCommand], null)
	_world.walkers.traveller_moved(player, true)
	_world.events.main.finish()
	assert_array([daycare.steps, raised.experience - before]).is_equal([2, 5])
	_world.screens.open(&"menu")
	_world.walkers.traveller_moved(player, true)
	assert_array([daycare.steps, raised.experience - before]).is_equal([2, 6])


func test_a_day_care_pokemon_named_by_a_text_its_species_gender_and_level() -> void:
	var texts: WgTextsService = _world.services.texts
	var named := _parent(&"mama", FEMALE)
	named.nickname = "Mom"
	_daycare().store(2, named)
	_daycare().store(2, _parent(&"papa", MALE))
	_daycare().store(5, _parent(&"blob", NONE))
	_world.services.story.set_value(&"variable_46", 2)
	# Its species, not its nickname, as the reference's.
	assert_str(texts.format("{daycare:variable_46,0}")).is_equal("Mama♀ Lv. 30")
	assert_str(texts.format("{daycare:variable_46, 1}")).is_equal("Papa♂ Lv. 30")
	assert_str(texts.format("{daycare:5,0}")).is_equal("Blob Lv. 30")
	for nothing: String in ["variable_46,2", "variable_47,0", "5", "5,x", "9,0"]:
		assert_str(texts.format("{daycare:%s}" % nothing)).is_empty()


func test_the_ball_passed_by_generation() -> void:
	var mother := _parent(&"mama", FEMALE, [&"tackle"], {"ball": &"ultra_ball"})
	var father := _parent(&"mama", MALE, [&"tackle"], {"ball": &"great_ball"})
	var ditto := _parent(&"ditto", NONE, [&"tackle"], {"ball": &"quick_ball"})
	var both: Array[StringName] = [&"great_ball", &"ultra_ball"]
	# Of one species; a female with Ditto; a male with Ditto.
	for case: Array in [
		[5, [&"poke_ball"], &"poke_ball", &"poke_ball"],
		[6, [&"ultra_ball"], &"ultra_ball", &"poke_ball"],
		[7, both, &"ultra_ball", &"great_ball"],
	]:
		Generation.follow(_world, case[0])
		var balls := {}
		for egg in _eggs(mother, father, 30):
			balls[egg.ball] = true
		assert_array(balls.keys()).contains_exactly_in_any_order(case[1])
		assert_str(_egg(mother, ditto).ball).is_equal(case[2])
		assert_str(_egg(father, ditto).ball).is_equal(case[3])


func test_an_everstone_passes_one_time_in_two_in_the_fourth_generation() -> void:
	var mother := _parent(&"mama", FEMALE, [&"tackle"], {"held_item": &"everstone"})
	mother.nature = 3
	var father := _parent(&"papa", MALE)
	var passed := func(egg: WgPokemon) -> bool: return egg.nature == 3
	Generation.follow(_world, 4)
	assert_int(_eggs(mother, father, 200).filter(passed).size()).is_between(75, 125)
	Generation.follow(_world, 5)
	assert_int(_eggs(mother, father, 50).filter(passed).size()).is_equal(50)


func test_a_hidden_ability_is_not_passed_with_ditto_in_the_fifth_generation() -> void:
	var ditto := _parent(&"ditto", NONE)
	var hidden := func(egg: WgPokemon) -> bool: return egg.ability_index == 2
	var mother := _parent(&"mama", FEMALE)
	mother.ability = &"hidden"
	var ordinary := _parent(&"mama", FEMALE)
	ordinary.ability = &"two"
	Generation.follow(_world, 5)
	assert_int(_eggs(mother, ditto, 200).filter(hidden).size()).is_less(20)
	assert_int(_eggs(mother, _parent(&"papa", MALE), 200).filter(hidden).size()).is_greater(90)
	# Another slot still is.
	var second := func(egg: WgPokemon) -> bool: return egg.ability_index == 1
	assert_int(_eggs(ordinary, ditto, 200).filter(second).size()).is_greater(140)
	Generation.follow(_world, 6)
	assert_int(_eggs(mother, ditto, 200).filter(hidden).size()).is_greater(90)


func test_a_destiny_knot_does_nothing_before_the_sixth_generation() -> void:
	var mother := _valued(&"mama", FEMALE, 100)
	var plain := _valued(&"papa", MALE, 200)
	var knot := _valued(&"papa", MALE, 200, {"held_item": &"destiny_knot"})
	var values := func(egg: WgPokemon) -> Dictionary: return egg.ivs
	Generation.follow(_world, 5)
	assert_array(_eggs(mother, knot, 20).map(values)).is_equal(_eggs(mother, plain, 20).map(values))
	Generation.follow(_world, 6)
	assert_int(_passed(_eggs(mother, knot, 20))["most"]).is_equal(5)
