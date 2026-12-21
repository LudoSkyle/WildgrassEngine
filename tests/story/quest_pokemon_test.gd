extends GdUnitTestSuite

# Quests asking for Pokémon (feature 7): a Pokémon caught met against the
# objective's conditions, its levels' bounds counted; eggs taken in counted;
# a Pokémon or an egg given as a quest's earning.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var bold := WgNature.new()
	bold.id = &"bold"
	bold.number = 1
	_world.natures.register(bold)
	(_world.species.find(&"aquamon") as WgSpecies).number = 7
	(_world.species.find(&"leafmon") as WgSpecies).forms[0].hatch_steps = 2560


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _ask(target: String, conditions: Dictionary, amount := 1) -> void:
	var objective := WgQuestObjective.new()
	objective.kind = &"catch_pokemon"
	objective.target = target
	objective.amount = amount
	objective.conditions = conditions
	var quest := WgQuest.new()
	quest.id = &"catch"
	quest.objectives = [objective]
	_world.quests.register(quest)
	_world.quests.start(&"catch")


func _egg() -> WgPokemon:
	var made := _world.make(&"plainmon", [&"tackle"], 1)
	made.steps_left = 10
	return made


func _caught(species: StringName, level := 50, more := {}) -> int:
	_world.quests.record(&"catch_pokemon", _world.make(species, [&"tackle"], level, more))
	return _world.quests.progress(&"catch", 0)


func test_the_levels_asked_count_their_bounds() -> void:
	_ask("plainmon", {"min_level": 10, "max_level": 20}, 9)
	(
		assert_array([_caught(&"plainmon", 9), _caught(&"plainmon", 10), _caught(&"plainmon", 20)])
		. is_equal([0, 1, 2])
	)
	assert_int(_caught(&"plainmon", 21)).is_equal(2)
	assert_int(_caught(&"aquamon", 15)).is_equal(2)


func test_a_level_asked_is_that_level_only() -> void:
	_ask("", {"level": 12}, 9)
	(
		assert_array([_caught(&"plainmon", 11), _caught(&"aquamon", 12), _caught(&"plainmon", 13)])
		. is_equal([0, 1, 1])
	)


func test_a_nature_types_and_a_number_asked_are_asked_of_the_pokemon() -> void:
	_ask("", {"nature": "bold", "types": ["grass", "water"]}, 9)
	assert_int(_caught(&"bushmon", 5, {"nature": &"hardy"})).is_equal(0)
	assert_int(_caught(&"aquamon", 5, {"nature": &"bold"})).is_equal(0)
	assert_int(_caught(&"bushmon", 5, {"nature": &"bold"})).is_equal(1)
	_world.quests.forget(&"catch")
	_ask("", {"number": 7}, 9)
	assert_array([_caught(&"plainmon"), _caught(&"aquamon")]).is_equal([0, 1])


func test_no_condition_asks_the_species_only_and_a_name_counts_as_before() -> void:
	_ask("aquamon", {}, 9)
	assert_array([_caught(&"plainmon"), _caught(&"aquamon", 1)]).is_equal([0, 1])
	_world.quests.record(&"catch_pokemon", &"aquamon")
	assert_int(_world.quests.progress(&"catch", 0)).is_equal(2)


func test_the_filter_sees_the_pokemon_after_its_conditions() -> void:
	var seen: Array[String] = []
	_world.hooks.add(
		&"quest_match",
		&"test",
		func(matches: bool, _objective: WgQuestObjective, target: Variant) -> bool:
			seen.append("%s %s" % [(target as WgPokemon).level, matches])
			return matches
	)
	_ask("plainmon", {"min_level": 10})
	_caught(&"plainmon", 5)
	assert_array(seen).is_equal(["5 false"])


func test_an_egg_taken_in_counts_in_the_party_or_a_box_a_hatched_pokemon_not() -> void:
	var objective := WgQuestObjective.new()
	objective.kind = &"obtain_egg"
	objective.amount = 9
	var quest := WgQuest.new()
	quest.id = &"eggs"
	quest.objectives = [objective]
	_world.quests.register(quest)
	_world.quests.start(&"eggs")
	_world.party.add(_world.make(&"plainmon"))
	_world.party.add(_egg())
	assert_int(_world.quests.progress(&"eggs", 0)).is_equal(1)
	for _i in 4:
		_world.party.add(_world.make(&"plainmon"))
	_world.party.receive(_egg())
	_world.party.receive(_world.make(&"plainmon"))
	assert_int(_world.quests.progress(&"eggs", 0)).is_equal(2)


func test_a_pokemon_and_an_egg_are_given_as_earnings() -> void:
	var quest := WgQuest.new()
	quest.id = &"gift"
	for given: Array in [
		[&"pokemon", ["aquamon"]],
		[&"pokemon", ["plainmon", 12]],
		[&"pokemon", [{"species": "bushmon", "level": 30, "nature": "bold"}]],
		[&"egg", ["leafmon"]],
	]:
		var earning := WgQuestEarning.new()
		earning.kind = given[0]
		earning.args = given[1]
		quest.earnings.append(earning)
	_world.quests.register(quest)
	_world.quests.start(&"gift")
	assert_bool(_world.quests.claim(&"gift")).is_true()
	var got: Array[String] = []
	for pokemon in _world.party.all():
		got.append(
			(
				"%s %d %s %d"
				% [pokemon.species, pokemon.level, pokemon.nature_data().id, pokemon.steps_left]
			)
		)
	assert_str(got[0].get_slice(" ", 0) + " " + got[0].get_slice(" ", 1)).is_equal("aquamon 5")
	assert_str(got[1].get_slice(" ", 1)).is_equal("12")
	assert_str(got[2]).is_equal("bushmon 30 bold 0")
	assert_str(got[3].get_slice(" ", 0) + " " + got[3].get_slice(" ", 1)).is_equal("leafmon 1")
	assert_int(_world.party.at(3).steps_left).is_equal(2560)
	assert_str(_world.party.at(3).egg_how).is_equal("received")
	assert_bool(_world.quests.is_claimed(&"gift")).is_true()


func test_an_egg_of_a_form_with_no_steps_still_is_an_egg() -> void:
	_world.party.give_egg("plainmon")
	assert_bool(_world.party.at(0).is_egg()).is_true()
	assert_int(_world.party.at(0).steps_left).is_equal(1)


func test_nothing_is_given_while_the_party_and_the_boxes_are_full() -> void:
	_world.boxes.config().count = 1
	_world.boxes.config().size = 1
	_world.boxes.config().grows = false
	for _i in 7:
		_world.party.receive(_world.make(&"plainmon"))
	assert_bool(_world.party.can_give("aquamon")).is_false()
	var quest := WgQuest.new()
	quest.id = &"gift"
	var earning := WgQuestEarning.new()
	earning.kind = &"pokemon"
	earning.args = ["aquamon"]
	quest.earnings = [earning]
	_world.quests.register(quest)
	_world.quests.start(&"gift")
	assert_bool(_world.quests.claim(&"gift")).is_false()
	assert_bool(_world.quests.is_claimed(&"gift")).is_false()


func test_a_species_nobody_knows_is_logged_and_nothing_given() -> void:
	_world.party.give_pokemon("nomon")
	_world.party.give_egg({"level": 3})
	assert_int(_world.party.size()).is_equal(0)
	(
		assert_array(_world.logged.filter(func(line: String) -> bool: return "to give" in line))
		. is_equal(["ERROR no species 'nomon' to give", "ERROR no species '' to give"])
	)
