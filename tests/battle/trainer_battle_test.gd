extends GdUnitTestSuite

# A trainer's battle in the logic (feature 33, step 7a): the trainers'
# catalog, its party made fresh, its words as it starts, sends a Pokémon
# out and ends, and the money won. Played on the screen:
# trainer_screen_test.gd.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _trainer(rows: Array = [], money := 20) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = &"joey"
	trainer.title = "Youngster"
	trainer.name = "Joey"
	trainer.money = money
	trainer.party.assign(rows)
	return trainer


## A trainer's battle of `own` against `foe`, with no critical hit.
func _battle(own: Array, foe: Array, trainer: WgTrainer = _trainer()) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"trainer")
	battle.config.critical_rates.assign([0])
	if trainer != null:
		battle.setup.trainers.assign([trainer])
	battle.setup.player = "Red"
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return events


func _message(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


func test_a_trainer_registered_or_from_a_source_is_found_an_unknown_one_is_null() -> void:
	var trainers := _world.battles.trainers
	trainers.register(_trainer())
	var given := _trainer()
	given.id = &"lucie"
	trainers.add_source(
		func(id: StringName) -> WgTrainer: return given if id == &"lucie" else null,
		func() -> Array[StringName]: return [&"lucie"]
	)
	assert_str(trainers.find(&"joey").name).is_equal("Joey")
	assert_object(trainers.find(&"lucie")).is_same(given)
	assert_object(trainers.find(&"nobody")).is_null()
	assert_array(trainers.ids()).contains_exactly_in_any_order([&"joey", &"lucie"])


func test_its_party_is_made_fresh_each_battle_a_range_drawn_again_an_unknown_species_left_out(
) -> void:
	var trainer := _trainer(
		[
			{"species": &"plainmon", "level": 12, "moves": [&"tackle"], "held_item": &"potion"},
			{"species": &"nobodymon", "level": 5},
			{"species": &"flamon", "min_level": 1, "max_level": 100},
		]
	)
	var levels: Dictionary[int, bool] = {}
	var first: Array[WgPokemon] = []
	for _try in 20:
		var made := trainer.make_party(_world.pokemon)
		assert_int(made.size()).is_equal(2)
		assert_str(made[0].species).is_equal("plainmon")
		assert_int(made[0].level).is_equal(12)
		assert_str(made[0].held_item).is_equal("potion")
		assert_str(made[0].moves[0].move).is_equal("tackle")
		assert_int(made[1].level).is_between(1, 100)
		levels[made[1].level] = true
		if first.is_empty():
			first = made
		else:
			assert_object(made[0]).is_not_same(first[0])
	# Drawn again each time.
	assert_int(levels.size()).is_greater(1)
	# A range upside down gives its lowest level.
	trainer.party.assign([{"species": &"flamon", "min_level": 30, "max_level": 10}])
	assert_int(trainer.make_party(_world.pokemon)[0].level).is_equal(30)


func test_a_row_of_form_minus_1_draws_its_form_each_battle_the_row_kept() -> void:
	var vivillon := WgSpecies.new()
	vivillon.id = &"vivillon"
	for number: int in [0, 1, 2, 30]:
		var form := WgSpeciesForm.new()
		form.form = number
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 50
		vivillon.forms.append(form)
	_world.species.register(vivillon)
	var trainer := _trainer([{"species": &"vivillon", "level": 12, "form": -1}])
	var forms: Dictionary[int, bool] = {}
	for _try in 40:
		forms[trainer.make_party(_world.pokemon)[0].form] = true
	assert_array(forms.keys()).contains_exactly_in_any_order([0, 1, 2])
	assert_int(trainer.party[0]["form"]).is_equal(-1)


func test_it_challenges_then_sends_out_its_first_pokemon_then_the_player_s_comes() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"flamon")])
	var events := battle.start()
	assert_array(World.said(events)).is_equal(
		[
			"trainer in",
			"wg.battle.trainer.challenge",
			"trainer out",
			"send_out flamon",
			"wg.battle.trainer.sent_out",
			"send_out plainmon",
			"wg.battle.go"
		]
	)
	assert_dict(events[1].values).is_equal({"title": "Youngster", "name": "Joey"})
	assert_dict(events[4].values).is_equal(
		{"title": "Youngster", "name": "Joey", "pokemon": "Flamon"}
	)


func test_a_trainer_s_battle_with_no_trainer_says_a_wild_one_s_words() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"flamon")], null)
	var events := battle.start()
	assert_array(World.keys(events)).is_equal(["wg.wild.appeared", "wg.battle.go"])
	battle.sides[1][0].hp = 1
	assert_array(World.keys(_turn(battle))).not_contains(
		["wg.battle.trainer.defeated", "wg.battle.trainer.prize"]
	)
	assert_int(battle.prize).is_equal(0)


func test_with_no_trainer_the_next_foe_appears_as_a_wild_one() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 5)],
		null
	)
	battle.start()
	var said := World.said(_turn(battle))
	var sent := said.find("send_out aquamon")
	assert_int(sent).is_greater(-1)
	assert_str(said[sent + 1]).is_equal("wg.wild.appeared")
	assert_array(said).not_contains(["wg.battle.trainer.sent_out"])


func test_its_next_pokemon_comes_at_the_end_of_the_turn_sent_out_with_its_words() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 5)]
	)
	battle.start()
	var events := _turn(battle)
	var said := World.said(events)
	var sent := said.find("send_out aquamon")
	assert_int(sent).is_greater(said.find("faint flamon"))
	assert_str(said[sent + 1]).is_equal("wg.battle.trainer.sent_out")
	assert_str(events[sent + 1].values["pokemon"]).is_equal("Aquamon")
	assert_str(battle.result).is_empty()


func test_each_of_its_pokemon_is_seen_in_the_pokedex_as_it_comes_out_its_form_with_it() -> void:
	var dex := _world.pokedex
	var second := _world.make(&"aquamon", [&"tackle"], 5)
	second.form = 1
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5), second]
	)
	battle.start()
	assert_bool(dex.is_seen(&"flamon", 0)).is_true()
	assert_bool(dex.is_seen(&"aquamon")).is_false()
	_turn(battle)
	assert_array(dex.forms_seen(&"aquamon")).is_equal([1])
	# The player's own are not the battle's to see.
	assert_bool(dex.is_seen(&"plainmon")).is_false()


func test_won_it_is_defeated_says_its_words_and_gives_its_money_by_its_last_level() -> void:
	var trainer := _trainer([], 20)
	trainer.won_text = "I lost!"
	trainer.lost_text = "I won!"
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100)],
		[_world.make(&"aquamon", [&"tackle"], 30), _world.make(&"flamon", [&"tackle"], 7)],
		trainer
	)
	battle.start()
	battle.sides[1][0].hp = 1
	_turn(battle)
	battle.sides[1][1].hp = 1
	var events := _turn(battle)
	assert_str(battle.result).is_equal("won")
	var keys := World.keys(events)
	var defeated := keys.find("wg.battle.trainer.defeated")
	assert_int(defeated).is_greater(keys.find("wg.battle.fainted.foe"))
	assert_array(keys.slice(defeated)).is_equal(
		["wg.battle.trainer.defeated", "I lost!", "wg.battle.trainer.prize"]
	)
	# 20 × level 7, the last one on the field.
	assert_int(battle.prize).is_equal(140)
	assert_dict(_message(events, "wg.battle.trainer.prize").values).is_equal(
		{"title": "Youngster", "name": "Joey", "player": "Red", "money": 140}
	)
	assert_dict(_message(events, "I lost!").values).contains_keys(["player"])


func test_a_prize_item_held_by_one_that_met_a_foe_doubles_the_money_not_one_on_the_bench() -> void:
	for case: Array in [
		[&"amulet_coin", 0, 100],
		[&"luck_incense", 0, 100],
		[&"amulet_coin", 1, 50],
		[&"potion", 0, 50],
	]:
		var own := [
			_world.make(&"plainmon", [&"tackle"], 100), _world.make(&"aquamon", [&"tackle"], 100)
		]
		(own[case[1]] as WgPokemon).held_item = case[0]
		var battle := _battle(own, [_world.make(&"flamon", [&"tackle"], 5)], _trainer([], 10))
		battle.start()
		battle.sides[1][0].hp = 1
		_turn(battle)
		assert_int(battle.prize).override_failure_message(str(case)).is_equal(case[2])
	# The config's own list.
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100, {"held_item": &"potion"})],
		[_world.make(&"flamon", [&"tackle"], 5)],
		_trainer([], 10)
	)
	battle.config.prize_items.assign(["potion"])
	battle.start()
	battle.sides[1][0].hp = 1
	_turn(battle)
	assert_int(battle.prize).is_equal(100)


func test_no_money_no_words_of_it_nor_a_text_left_empty() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5)],
		_trainer([], 0)
	)
	battle.start()
	battle.sides[1][0].hp = 1
	var keys := World.keys(_turn(battle))
	assert_str(keys.back()).is_equal("wg.battle.trainer.defeated")
	assert_int(battle.prize).is_equal(0)


func test_lost_it_says_its_text_and_gives_no_money() -> void:
	var trainer := _trainer()
	trainer.won_text = "I lost!"
	trainer.lost_text = "I won!"
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 5)],
		[_world.make(&"flamon", [&"tackle"], 100)],
		trainer
	)
	battle.start()
	battle.sides[0][0].hp = 1
	var keys := World.keys(_turn(battle))
	assert_str(battle.result).is_equal("lost")
	assert_str(keys.back()).is_equal("I won!")
	assert_array(keys).not_contains(["I lost!", "wg.battle.trainer.defeated"])
	assert_int(battle.prize).is_equal(0)
	# With none, nothing.
	trainer.lost_text = ""
	battle = _battle(
		[_world.make(&"plainmon", [&"tackle"], 5)],
		[_world.make(&"flamon", [&"tackle"], 100)],
		trainer
	)
	battle.start()
	battle.sides[0][0].hp = 1
	assert_str(World.keys(_turn(battle)).back()).is_equal("wg.battle.fainted")


func test_its_picture_comes_back_before_its_last_words_won_or_lost_none_without_a_trainer() -> void:
	for case: Array in [[100, 5, "", "wg.battle.trainer.defeated"], [5, 100, "", ""]]:
		var trainer := _trainer([], 0)
		trainer.lost_text = case[2]
		var battle := _battle(
			[_world.make(&"plainmon", [&"tackle"], case[0])],
			[_world.make(&"flamon", [&"tackle"], case[1])],
			trainer
		)
		battle.start()
		battle.sides[1 if case[0] == 100 else 0][0].hp = 1
		var said := World.said(_turn(battle))
		var back := said.find("trainer back")
		assert_int(back).override_failure_message(str(case)).is_greater(0)
		assert_array(said.slice(back + 1)).is_equal([case[3]] if case[3] != "" else [])
		assert_int(said.count("trainer back")).is_equal(1)
	# Lost with its text: it comes back, then says it.
	var trainer := _trainer()
	trainer.lost_text = "I won!"
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 5)],
		[_world.make(&"flamon", [&"tackle"], 100)],
		trainer
	)
	battle.start()
	battle.sides[0][0].hp = 1
	assert_array(World.said(_turn(battle)).slice(-2)).is_equal(["trainer back", "I won!"])
	# No trainer: no picture.
	battle = _battle(
		[_world.make(&"plainmon", [&"tackle"], 100)], [_world.make(&"flamon", [&"tackle"], 5)], null
	)
	var said := World.said(battle.start())
	battle.sides[1][0].hp = 1
	said.append_array(World.said(_turn(battle)))
	(
		assert_array(said.filter(func(text: String) -> bool: return text.begins_with("trainer")))
		. is_empty()
	)


func test_its_pokemon_still_out_go_back_unsaid_before_its_picture_comes_back() -> void:
	# Lost: the foe's Pokémon goes back; won: none, the player's staying
	# out; a fainted one not.
	for case: Array in [[5, 100, ["recall flamon"]], [100, 5, []]]:
		var battle := _battle(
			[_world.make(&"plainmon", [&"tackle"], case[0])],
			[_world.make(&"flamon", [&"tackle"], case[1])],
			_trainer([], 0)
		)
		battle.start()
		battle.sides[0 if case[0] == 5 else 1][0].hp = 1
		var said := World.said(_turn(battle))
		var back := said.find("trainer back")
		assert_int(back).is_greater(0)
		var recalled := said.filter(func(text: String) -> bool: return text.begins_with("recall"))
		assert_array(recalled).override_failure_message(str(said)).is_equal(case[2])
		if not recalled.is_empty():
			assert_str(said[back - 1]).is_equal(recalled[-1])


func test_lost_in_a_double_both_of_its_pokemon_go_back_in_place_order() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 5)],
		[_world.make(&"flamon", [&"tackle"], 100), _world.make(&"aquamon", [&"tackle"], 100)]
	)
	battle.setup.double = true
	battle.start()
	battle.sides[0][0].hp = 1
	var said := World.said(_turn(battle))
	var back := said.find("trainer back")
	assert_array(said.slice(back - 2, back)).override_failure_message(str(said)).is_equal(
		["recall flamon", "recall aquamon"]
	)
	var recalls := said.filter(func(text: String) -> bool: return text.begins_with("recall"))
	assert_int(recalls.size()).is_equal(2)


## A trainer's battle, the player with two Pokémon against two, its first
## one about to be knocked out.
func _two_on_two() -> WgBattle:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle"], 100), _world.make(&"aquamon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 5)]
	)
	battle.start()
	battle.sides[1][0].hp = 1
	return battle


func test_its_pokemon_knocked_out_the_player_is_asked_to_switch_before_its_next_comes() -> void:
	var battle := _two_on_two()
	var said := World.said(_turn(battle))
	assert_array(said).contains(["faint flamon"])
	assert_array(said).not_contains(["send_out aquamon", "wg.battle.trainer.sent_out"])
	var next: WgBattler = battle.sides[1][1]
	assert_object(battle.offered).is_same(next)
	assert_dict(battle.needs()).is_equal({"kind": &"offer", "battler": next})
	assert_bool(battle.has_chosen()).is_false()
	# No turn meanwhile.
	battle.choose(WgBattleChoice.use(0))
	var turn := battle.turn
	assert_array(World.said(battle.play_turn())).is_empty()
	assert_int(battle.turn).is_equal(turn)
	# No: its Pokémon comes, the player's stays.
	assert_array(World.said(battle.replace(-1))).is_equal(
		["send_out aquamon", "wg.battle.trainer.sent_out"]
	)
	assert_object(battle.offered).is_null()
	assert_object(battle.active(1)).is_same(next)
	assert_object(battle.active(0)).is_same(battle.sides[0][0])
	assert_str(battle.needs()["kind"]).is_equal("choice")


func test_switching_the_player_s_pokemon_comes_first_then_the_trainer_s() -> void:
	var battle := _two_on_two()
	_turn(battle)
	var said := World.said(battle.replace(1))
	assert_array(said).is_equal(
		[
			said[0],
			"recall plainmon",
			"send_out aquamon",
			said[3],
			"send_out aquamon",
			"wg.battle.trainer.sent_out"
		]
	)
	assert_str(said[0]).starts_with("wg.battle.come_back")
	assert_str(said[3]).starts_with("wg.battle.go")
	assert_object(battle.active(0)).is_same(battle.sides[0][1])
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	assert_object(battle.offered).is_null()


func test_a_pokemon_that_cannot_come_answers_nothing_the_question_still_asked() -> void:
	var battle := _two_on_two()
	_turn(battle)
	var egg: WgBattler = battle.sides[0][1]
	egg.pokemon.steps_left = 100
	for index: int in [0, 1, 2, -2, 99]:
		assert_array(battle.replace(index)).override_failure_message(str(index)).is_empty()
		assert_object(battle.offered).is_same(battle.sides[1][1])
	# Fainted: no more.
	egg.pokemon.steps_left = 0
	egg.hp = 0
	assert_array(battle.replace(1)).is_empty()
	assert_str(battle.needs()["kind"]).is_equal("offer")


func test_no_switch_asked_with_the_style_set_no_trainer_no_other_able_or_its_own_down() -> void:
	# The `battle_style` option set.
	var battle := _two_on_two()
	battle.setup.offers_switch = false
	assert_array(World.said(_turn(battle))).contains(["send_out aquamon"])
	assert_object(battle.offered).is_null()
	# No trainer.
	battle = _battle(
		[_world.make(&"plainmon", [&"tackle"], 100), _world.make(&"aquamon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 5)],
		null
	)
	battle.start()
	battle.sides[1][0].hp = 1
	_turn(battle)
	assert_object(battle.offered).is_null()
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	# Its other Pokémon fainted, or an egg.
	for case: String in ["fainted", "egg"]:
		battle = _two_on_two()
		if case == "egg":
			battle.sides[0][1].pokemon.steps_left = 100
		else:
			battle.sides[0][1].hp = 0
		_turn(battle)
		assert_object(battle.offered).override_failure_message(case).is_null()
		assert_object(battle.active(1)).is_same(battle.sides[1][1])
	# The player's Pokémon knocked out too (Double-Edge's recoil): its
	# trainer's comes, then the player's replacement is asked.
	battle = _battle(
		[_world.make(&"plainmon", [&"double_edge"], 50), _world.make(&"aquamon", [&"tackle"], 100)],
		[_world.make(&"flamon", [&"tackle"], 5), _world.make(&"aquamon", [&"tackle"], 5)]
	)
	battle.start()
	battle.sides[0][0].hp = 1
	battle.sides[1][0].hp = 1
	_turn(battle)
	assert_bool((battle.sides[0][0] as WgBattler).is_alive()).is_false()
	assert_object(battle.offered).is_null()
	assert_object(battle.active(1)).is_same(battle.sides[1][1])
	assert_str(battle.needs()["kind"]).is_equal("replace")
