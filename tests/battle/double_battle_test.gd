extends GdUnitTestSuite

# A double battle in the logic (feature 33, step 8): two of each side, each
# of the player's choosing, its targets, a move on several, the bag, the
# switches and the replacements. Played on the screen:
# double_screen_test.gd.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_move(&"pound", &"adjacent_pokemon")
	_move(&"jab", &"adjacent_foe")
	_move(&"aim", &"any_other_pokemon")
	_move(&"surf", &"adjacent_all_pokemon", WgMove.Category.SPECIAL, &"water")
	_move(&"swarm", &"random_foe")
	_move(&"cheer", &"adjacent_ally", WgMove.Category.STATUS)
	_move(&"guard", &"user_or_adjacent_ally", WgMove.Category.STATUS)
	_move(&"song", &"all_pokemon", WgMove.Category.STATUS)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _move(
	id: StringName, target: StringName, category := WgMove.Category.PHYSICAL, type := &"normal"
) -> void:
	var move := WgMove.new()
	move.id = id
	move.name = String(id).capitalize()
	move.type = type
	move.category = category
	move.power = 0 if category == WgMove.Category.STATUS else 40
	move.accuracy = 0
	move.pp = 10
	move.target = target
	_world.moves.register(move)


func _item(id: StringName, kind: StringName, data := {}, count := 1) -> void:
	var item := WgItem.new()
	item.id = id
	item.kind = kind
	item.name = String(id).capitalize()
	item.battle_usable = true
	item.consumed = true
	item.data = data
	_world.items.register(item)
	_world.bag.add(id, count)


## A wild double: `own` against `foe`, each a list of Pokémon.
func _double(own: Array, foe: Array, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	return battle


func _pair(species: Array, known: Array = [&"tackle"], level := 50) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known, level))
	return made


## The HP each battler of `events` lost, by its species.
static func _lost(events: Array[WgBattleEvent]) -> Dictionary:
	var lost := {}
	for event in events:
		if event.kind == &"hp" and event.to < event.from:
			var id := event.battler.pokemon.species
			lost[id] = int(lost.get(id, 0)) + event.from - event.to
	return lost


func test_a_wild_double_starts_with_both_foes_then_both_of_the_player_s_in_one_line_each() -> void:
	var battle := _double(_pair([&"plainmon", &"leafmon"]), _pair([&"flamon", &"aquamon"]))
	var events := battle.start()
	(
		assert_array(World.said(events))
		. is_equal(
			[
				"send_out flamon",
				"send_out aquamon",
				"wg.wild.appeared.two",
				"send_out plainmon",
				"send_out leafmon",
				"wg.battle.go.two",
			]
		)
	)
	assert_dict(events[2].values).is_equal({"name": "Flamon", "other": "Aquamon"})
	assert_dict(events[5].values).is_equal({"pokemon": "Plainmon", "other": "Leafmon"})
	assert_int(battle.active(1, 1).position).is_equal(1)
	assert_object(battle.active(0, 1).pokemon.species).is_equal(&"leafmon")


func test_both_foes_are_seen_in_the_pokedex_as_they_come() -> void:
	var battle := _double(_pair([&"plainmon"]), _pair([&"flamon", &"aquamon"]))
	battle.start()
	assert_bool(_world.pokedex.is_seen(&"flamon")).is_true()
	assert_bool(_world.pokedex.is_seen(&"aquamon")).is_true()


func test_with_one_able_the_player_fights_both_alone_its_other_place_empty() -> void:
	var own := _pair([&"plainmon", &"leafmon"])
	own[1].hp = 0
	var battle := _double(own, _pair([&"flamon", &"aquamon"]))
	var keys := World.keys(battle.start())
	assert_str(keys.back()).is_equal("wg.battle.go")
	assert_object(battle.active(0, 1)).is_null()
	assert_str(battle.needs()["battler"].pokemon.species).is_equal("plainmon")
	battle.choose(WgBattleChoice.use(0))
	assert_bool(battle.has_chosen()).is_true()


func test_each_of_the_player_s_chooses_in_turn_and_the_turn_waits_for_both() -> void:
	var battle := _double(_pair([&"plainmon", &"leafmon"]), _pair([&"flamon", &"aquamon"]))
	battle.start()
	var first: WgBattler = battle.needs()["battler"]
	assert_str(first.pokemon.species).is_equal("plainmon")
	battle.choose(WgBattleChoice.use(0))
	assert_bool(battle.has_chosen()).is_false()
	assert_array(battle.play_turn()).is_empty()
	assert_int(battle.turn).is_equal(0)
	assert_str(battle.needs()["battler"].pokemon.species).is_equal("leafmon")
	battle.choose(WgBattleChoice.use(0, 1, 1))
	assert_bool(battle.has_chosen()).is_true()
	var events := battle.play_turn()
	assert_int(battle.turn).is_equal(1)
	assert_int(World.keys(events).count("wg.battle.used")).is_equal(2)
	assert_int(World.keys(events).count("wg.battle.used.wild")).is_equal(2)
	assert_str(battle.needs()["battler"].pokemon.species).is_equal("plainmon")


func test_the_last_choice_is_taken_back_an_item_back_in_the_bag() -> void:
	_item(&"potion", &"heal", {"hp": 20})
	var battle := _double(_pair([&"plainmon", &"leafmon"]), _pair([&"flamon", &"aquamon"]))
	battle.start()
	assert_bool(battle.take_back()).is_false()
	battle.sides[0][0].hp -= 50
	battle.choose(WgBattleChoice.use_item(&"potion", 0))
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_str(battle.needs()["battler"].pokemon.species).is_equal("leafmon")
	assert_bool(battle.take_back()).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	assert_str(battle.needs()["battler"].pokemon.species).is_equal("plainmon")
	battle.choose(WgBattleChoice.use(0))
	assert_bool(battle.take_back()).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_a_move_on_one_hits_the_foe_aimed_at_and_another_of_its_side_once_it_fell() -> void:
	var battle := _double(
		_pair([&"plainmon", &"leafmon"], [&"pound"], 100),
		_pair([&"flamon", &"aquamon"], [&"pound"], 5)
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0, 1, 1))
	battle.choose(WgBattleChoice.use(0, 1, 1))
	var events := battle.play_turn()
	# The first knocked Aquamon out: the second hits Flamon.
	var said := World.said(events)
	assert_int(said.find("faint aquamon")).is_greater(-1)
	assert_bool(_lost(events).has(&"flamon")).is_true()


func test_an_ally_aimed_at_and_fallen_leaves_the_move_with_no_target() -> void:
	var battle := _double(
		_pair([&"plainmon", &"leafmon"], [&"pound"]), _pair([&"flamon", &"aquamon"])
	)
	battle.start()
	battle.active(0, 1).hp = 0
	battle.choose(WgBattleChoice.use(0, 0, 1))
	var keys := World.keys(battle.play_turn())
	assert_int(keys.find("wg.battle.nothing")).is_equal(keys.find("wg.battle.used") + 1)


func test_a_move_on_several_deals_three_quarters_to_each_whole_on_one() -> void:
	var foes := _pair([&"plainmon", &"plainmon"], [&"splash"])
	var battle := _double(_pair([&"plainmon"], [&"surf", &"tackle"]), foes)
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	var spread := _lost(battle.play_turn())
	var single := _double(_pair([&"plainmon"], [&"surf"]), _pair([&"plainmon"], [&"splash"]))
	single.setup.double = false
	single.start()
	single.choose(WgBattleChoice.use(0))
	var whole := _lost(single.play_turn())
	assert_int(int(spread[&"plainmon"])).is_equal(2 * floori(whole[&"plainmon"] * 0.75))


func test_a_ball_is_refused_while_two_foes_stand_and_after_the_other_chose() -> void:
	_item(&"poke_ball", &"ball", {"catch_rate": 1.0}, 3)
	var battle := _double(_pair([&"plainmon", &"leafmon"]), _pair([&"flamon", &"aquamon"]))
	battle.start()
	var keys := World.keys(battle.choose(WgBattleChoice.use_item(&"poke_ball")))
	assert_array(keys).is_equal(["wg.bag.two_foes"])
	battle.active(1, 1).hp = 0
	battle.choose(WgBattleChoice.use(0))
	keys = World.keys(battle.choose(WgBattleChoice.use_item(&"poke_ball")))
	assert_array(keys).is_equal(["wg.bag.not_focused"])
	assert_int(_world.bag.count(&"poke_ball")).is_equal(3)


func test_a_switch_to_the_one_the_other_chose_is_refused() -> void:
	var own := _pair([&"plainmon", &"leafmon", &"aquamon"])
	var battle := _double(own, _pair([&"flamon", &"aquamon"]))
	battle.start()
	battle.choose(WgBattleChoice.switch_to(2))
	var events := battle.choose(WgBattleChoice.switch_to(2))
	assert_array(World.keys(events)).is_equal(["wg.battle.already_chosen"])
	assert_dict(events[0].values).is_equal({"pokemon": "Aquamon"})
	assert_bool(battle.has_chosen()).is_false()


func test_a_fainted_one_is_replaced_in_its_place_none_left_the_place_stays_empty() -> void:
	var own := _pair([&"plainmon", &"leafmon", &"aquamon"], [&"splash"], 50)
	var battle := _double(own, _pair([&"flamon", &"icemon"], [&"splash"], 50))
	battle.start()
	battle.active(0, 1).hp = 0
	assert_dict(battle.needs()).is_equal({"kind": &"replace", "position": 1})
	assert_array(World.said(battle.replace(2))).contains(["send_out aquamon"])
	(
		assert_array([battle.active(0, 0).pokemon.species, battle.active(0, 1).pokemon.species])
		. is_equal([&"plainmon", &"aquamon"])
	)
	# None left: the place stays empty, the first chooses alone.
	battle.active(0, 1).hp = 0
	assert_str(battle.needs()["kind"]).is_equal("choice")
	assert_object(battle.needs()["battler"]).is_same(battle.active(0, 0))
	battle.choose(WgBattleChoice.use(0))
	assert_bool(battle.has_chosen()).is_true()


func test_a_failed_escape_keeps_the_first_s_choice_the_second_does_nothing() -> void:
	var battle := _double(
		_pair([&"plainmon", &"leafmon"], [&"growl"], 5),
		_pair([&"flamon", &"aquamon"], [&"growl"], 100)
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	assert_array(World.keys(battle.choose(WgBattleChoice.run()))).is_equal(["wg.battle.no_escape"])
	assert_bool(battle.has_chosen()).is_true()
	assert_bool(battle.take_back()).is_false()
	var keys := World.keys(battle.play_turn())
	assert_int(keys.count("wg.battle.used")).is_equal(1)


func test_running_away_weighs_the_foe_in_front() -> void:
	# The second of the player's, slow, before a fast foe: it fails; the
	# slow foe is the first's.
	var battle := _double(
		[_world.make(&"plainmon", [&"growl"], 50), _world.make(&"leafmon", [&"growl"], 5)],
		[_world.make(&"flamon", [&"growl"], 1), _world.make(&"aquamon", [&"growl"], 100)]
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	assert_array(World.keys(battle.choose(WgBattleChoice.run()))).is_equal(["wg.battle.no_escape"])


func test_who_may_be_aimed_at_by_each_kind_of_move() -> void:
	var battle := _double(_pair([&"plainmon", &"leafmon"]), _pair([&"flamon", &"aquamon"]))
	battle.start()
	var own := battle.active(0, 0)
	var names := func(id: StringName) -> Array:
		var found := []
		for target in battle.choosable_targets(own, _world.moves.find(id)):
			found.append(String(target.pokemon.species))
		return found
	assert_array(names.call(&"pound")).is_equal(["flamon", "aquamon", "leafmon"])
	assert_array(names.call(&"aim")).is_equal(["flamon", "aquamon", "leafmon"])
	assert_array(names.call(&"jab")).is_equal(["flamon", "aquamon"])
	assert_array(names.call(&"cheer")).is_equal(["leafmon"])
	assert_array(names.call(&"guard")).is_equal(["plainmon", "leafmon"])
	for none: StringName in [&"surf", &"swarm", &"splash", &"haze", &"heal_bell"]:
		assert_array(names.call(none)).is_empty()
	battle.setup.double = false
	assert_array(names.call(&"pound")).is_empty()


func test_each_kind_reaches_its_targets() -> void:
	var battle := _double(_pair([&"plainmon", &"leafmon"]), _pair([&"flamon", &"aquamon"]))
	battle.start()
	var own := battle.active(0, 0)
	var reached := func(id: StringName, side := 1, position := 0) -> Array:
		var found := []
		for target in battle._targets(own, _world.moves.find(id), side, position):
			found.append(String(target.pokemon.species))
		return found
	assert_array(reached.call(&"surf")).is_equal(["flamon", "aquamon", "leafmon"])
	assert_array(reached.call(&"wave")).is_equal(["flamon", "aquamon"])
	assert_array(reached.call(&"heal_bell")).is_equal(["plainmon", "leafmon"])
	assert_array(reached.call(&"cheer")).is_equal(["leafmon"])
	assert_array(reached.call(&"guard", 0, 1)).is_equal(["leafmon"])
	assert_array(reached.call(&"guard")).is_equal(["plainmon"])
	assert_array(reached.call(&"pound", 0, 1)).is_equal(["leafmon"])
	assert_array(reached.call(&"pound", 1, 1)).is_equal(["aquamon"])
	# Every Pokémon: the foes, the ally, then the user, as the reference's.
	assert_array(reached.call(&"song")).is_equal(["flamon", "aquamon", "leafmon", "plainmon"])
	assert_array(reached.call(&"aim")).is_equal(["flamon"])


func test_a_random_foe_is_drawn_between_the_two() -> void:
	var drawn := {}
	for seed in 20:
		var battle := _double(
			_pair([&"plainmon", &"leafmon"]), _pair([&"flamon", &"aquamon"]), seed
		)
		battle.start()
		var found := battle._targets(battle.active(0, 0), _world.moves.find(&"swarm"), 1, 0)
		assert_int(found.size()).is_equal(1)
		drawn[found[0].pokemon.species] = true
	assert_int(drawn.size()).is_equal(2)


func test_a_wild_foe_aims_at_either_of_the_player_s() -> void:
	var aimed := {}
	for seed in 20:
		var battle := _double(
			_pair([&"plainmon", &"leafmon"], [&"splash"]),
			_pair([&"flamon", &"aquamon"], [&"pound"], 5),
			seed
		)
		battle.start()
		battle.choose(WgBattleChoice.use(0))
		battle.choose(WgBattleChoice.use(0))
		for species: StringName in _lost(battle.play_turn()):
			aimed[species] = true
	assert_array(aimed.keys()).contains_exactly_in_any_order([&"plainmon", &"leafmon"])


func test_a_trainer_s_next_comes_in_the_place_of_the_one_that_fell() -> void:
	var trainer := WgTrainer.new()
	trainer.title = "Twins"
	trainer.name = "Amy"
	var own := [
		_world.make(&"plainmon", [&"pound"], 100),
		_world.make(&"leafmon", [&"splash"], 100),
		_world.make(&"birdmon", [&"splash"], 100)
	]
	var battle := _double(own, _pair([&"flamon", &"aquamon", &"icemon"], [&"splash"], 5))
	battle.setup.kind = &"trainer"
	battle.setup.trainers.assign([trainer])
	var events := battle.start()
	assert_array(World.keys(events)).contains(["wg.battle.trainer.sent_out.two"])
	battle.choose(WgBattleChoice.use(0, 1, 1))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	# A double offers no switch, the player's third able to come.
	assert_object(battle.active(1, 1).pokemon.species).is_equal(&"icemon")
	assert_object(battle.offered).is_null()


func test_both_of_the_player_s_gain_from_each_foe_that_fell() -> void:
	for id: StringName in [&"flamon", &"aquamon"]:
		_world.species.find(id).forms[0].base_experience = 100
	var own := _pair([&"plainmon", &"leafmon"], [&"surf"], 30)
	var before: Array = own.map(func(pokemon: WgPokemon) -> int: return pokemon.experience)
	var battle := _double(own, _pair([&"flamon", &"aquamon"], [&"splash"], 2))
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_str(battle.result).is_equal("won")
	var gains := {}
	for event in events:
		if event.kind == &"experience":
			var id := event.battler.pokemon.species
			gains[id] = int(gains.get(id, 0)) + 1
	assert_dict(gains).is_equal({&"plainmon": 2, &"leafmon": 2})
	for at in 2:
		assert_int(own[at].experience).is_greater(before[at])


## The kinds of `events` from the first gain said to the last experience
## event: a run the Studio look shows in one screen.
static func _gained_run(events: Array[WgBattleEvent]) -> Array:
	var first := events.find_custom(
		func(event: WgBattleEvent) -> bool: return event.key.begins_with("wg.battle.gained")
	)
	var last := 0
	for at in events.size():
		if events[at].kind == &"experience":
			last = at
	return events.slice(first, last + 1).map(
		func(event: WgBattleEvent) -> String:
			return event.key if event.kind == &"message" else String(event.kind)
	)


func test_foes_knocked_out_by_one_move_give_in_one_run() -> void:
	for id: StringName in [&"flamon", &"aquamon"]:
		_world.species.find(id).forms[0].base_experience = 100
	var battle := _double(
		_pair([&"plainmon", &"leafmon"], [&"surf"], 30),
		_pair([&"flamon", &"aquamon"], [&"splash"], 2)
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	(
		assert_array(_gained_run(battle.play_turn()))
		. is_equal(
			[
				"wg.battle.gained",
				"experience",
				"wg.battle.gained",
				"experience",
				"wg.battle.gained",
				"experience",
				"wg.battle.gained",
				"experience",
			]
		)
	)


func test_foes_knocked_out_at_the_end_of_the_turn_give_together_after_its_effects() -> void:
	for id: StringName in [&"flamon", &"aquamon"]:
		_world.species.find(id).forms[0].base_experience = 100
	var battle := _double(
		_pair([&"plainmon", &"leafmon"], [&"splash"], 30),
		_pair([&"flamon", &"aquamon"], [&"splash"], 2)
	)
	battle.start()
	for foe: WgBattler in battle.sides[1]:
		foe.status = &"poison"
		foe.status_effect = WgBattle.STATUS_EFFECTS[&"poison"].new(battle, foe)
		foe.hp = 1
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	var faints := events.filter(func(event: WgBattleEvent) -> bool: return event.kind == &"faint")
	assert_int(faints.size()).is_equal(2)
	assert_int(events.find(faints[1])).is_less(
		events.find_custom(
			func(event: WgBattleEvent) -> bool: return event.key.begins_with("wg.battle.gained")
		)
	)
	(
		assert_array(_gained_run(events))
		. is_equal(
			[
				"wg.battle.gained",
				"experience",
				"wg.battle.gained",
				"experience",
				"wg.battle.gained",
				"experience",
				"wg.battle.gained",
				"experience",
			]
		)
	)
