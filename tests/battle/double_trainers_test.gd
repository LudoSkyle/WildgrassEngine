extends GdUnitTestSuite

# Two trainers against the player in the logic (feature 33, step 8): each
# sends its own to its place, its AI of its level, its bag, both beaten
# together, the money of both places; a lone trainer fighting double. On
# the screen: double_trainers_screen_test.gd.

const World := preload("res://tests/support/battle_world.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _trainer(title: String, name: String, money := 10, ai := 0) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = StringName(name.to_lower())
	trainer.title = title
	trainer.name = name
	trainer.money = money
	trainer.ai = ai
	trainer.won_text = "%s lost!" % name
	trainer.lost_text = "%s won!" % name
	return trainer


func _team(species: Array, known: Array, level: int) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known, level))
	return made


## Amy's `first` and Lou's `second` against `own`, a double; each trainer's
## bag given (`bags`).
func _two(own: Array, first: Array, second: Array, bags: Array = [{}, {}]) -> WgBattle:
	var setup := WgBattleSetup.wild(own, first + second)
	setup.kind = &"trainer"
	setup.double = true
	setup.player = "Red"
	setup.trainers.assign([_trainer("Twins", "Amy", 10), _trainer("Ace", "Lou", 30, 4)])
	setup.trainer_bags.assign(bags)
	for index in first.size() + second.size():
		setup.trainer_indexes[1].append(0 if index < first.size() else 1)
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	battle.config.random_min = 100
	battle.config.critical_rates.assign([0])
	return battle


func _message(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


func test_two_challenge_together_then_each_sends_its_first_to_its_place() -> void:
	var battle := _two(
		_team([&"plainmon", &"leafmon"], [&"splash"], 50),
		_team([&"flamon", &"aquamon"], [&"splash"], 5),
		_team([&"icemon"], [&"splash"], 5)
	)
	var events := battle.start()
	(
		assert_array(World.said(events))
		. is_equal(
			[
				"trainer in",
				"wg.battle.trainer.challenge.two",
				"trainer out",
				"send_out flamon",
				"send_out icemon",
				"wg.battle.trainer.sent_out",
				"wg.battle.trainer.sent_out",
				"send_out plainmon",
				"send_out leafmon",
				"wg.battle.go.two",
			]
		)
	)
	(
		assert_dict(events[1].values)
		. is_equal(
			{
				"title": "Twins",
				"name": "Amy",
				"other_title": "Ace",
				"other_name": "Lou",
			}
		)
	)
	assert_dict(events[5].values).is_equal({"title": "Twins", "name": "Amy", "pokemon": "Flamon"})
	assert_dict(events[6].values).is_equal({"title": "Ace", "name": "Lou", "pokemon": "Icemon"})
	# One box: Lou's line under Amy's.
	assert_array([events[5].what, events[6].what]).is_equal([&"", &"joined"])
	assert_object(battle.active(1, 1).pokemon.species).is_equal(&"icemon")


func test_each_one_s_next_comes_to_its_place_none_left_its_place_stays_empty() -> void:
	var battle := _two(
		_team([&"plainmon", &"leafmon"], [&"splash"], 50),
		_team([&"flamon", &"aquamon"], [&"splash"], 5),
		_team([&"icemon"], [&"splash"], 5)
	)
	battle.start()
	# Lou has no other: Amy's Aquamon does not take its place.
	battle.active(1, 1).hp = 0
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_object(battle.active(1, 1).pokemon.species).is_equal(&"icemon")
	var aquamon: WgBattler = battle.sides[1][1]
	assert_bool(aquamon.on_field()).is_false()
	battle.active(1, 0).hp = 0
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_object(battle.active(1, 0).pokemon.species).is_equal(&"aquamon")
	assert_str(_message(events, "wg.battle.trainer.sent_out").values["name"]).is_equal("Amy")


func test_roar_drags_out_one_of_its_trainer_s_only() -> void:
	var battle := _two(
		_team([&"plainmon", &"leafmon"], [&"roar"], 50),
		_team([&"flamon"], [&"splash"], 5),
		_team([&"icemon", &"aquamon"], [&"splash"], 5)
	)
	battle.start()
	# Amy has no other: Roar on Flamon fails; on Icemon, Lou's Aquamon comes.
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.choose(WgBattleChoice.use(0, 1, 1))
	var events := battle.play_turn()
	assert_object(battle.active(1, 0).pokemon.species).is_equal(&"flamon")
	assert_object(battle.active(1, 1).pokemon.species).is_equal(&"aquamon")
	assert_object(_message(events, "wg.battle.failed")).is_not_null()


func test_each_one_s_ai_has_its_level_and_its_bag() -> void:
	var item := WgItem.new()
	item.id = &"x_attack"
	item.kind = &"stat_boost"
	item.name = "X Attack"
	item.battle_usable = true
	item.data = {"stat": &"attack", "count": 2}
	_world.items.register(item)
	var battle := _two(
		_team([&"plainmon", &"leafmon"], [&"splash"], 50),
		_team([&"flamon"], [&"tackle"], 5),
		_team([&"icemon"], [&"tackle"], 5),
		[{}, {&"x_attack": 1}]
	)
	battle.start()
	var amy := battle.active(1, 0)
	var lou := battle.active(1, 1)
	assert_int(BattleAi.level_of(battle, amy)).is_equal(0)
	assert_int(BattleAi.level_of(battle, lou)).is_equal(4)
	assert_bool(BattleAi.can(battle, "items", amy)).is_false()
	assert_bool(BattleAi.can(battle, "items", lou)).is_true()
	assert_int(BattleAi.level_of(battle, battle.active(0))).is_equal(0)
	# Lou's AI takes it from Lou's bag, said with Lou's name.
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	assert_str(_message(events, "wg.battle.item.used").values["player"]).is_equal("Lou")
	assert_dict(battle.setup.trainer_bags[1]).is_empty()
	assert_object(BattleTrainer.trainer_of(battle, battle.active(0))).is_null()


func test_beaten_together_both_named_each_one_s_words_then_the_money_of_both_places() -> void:
	var battle := _two(
		_team([&"plainmon", &"leafmon"], [&"pound"], 100),
		_team([&"flamon"], [&"splash"], 5),
		_team([&"icemon"], [&"splash"], 7)
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.choose(WgBattleChoice.use(0, 1, 1))
	var events := battle.play_turn()
	assert_str(battle.result).is_equal("won")
	var said := World.said(events)
	var end := said.find("trainer back")
	assert_array(said.slice(end)).is_equal(
		[
			"trainer back",
			"wg.battle.trainer.defeated.two",
			"Amy lost!",
			"Lou lost!",
			"wg.battle.trainer.prize"
		]
	)
	# Amy's 10 × 5, Lou's 30 × 7.
	assert_int(battle.prize).is_equal(260)
	assert_int(_message(events, "wg.battle.trainer.prize").values["money"]).is_equal(260)
	assert_str(_message(events, "Lou lost!").values["name"]).is_equal("Lou")


func test_won_only_once_both_foes_are_down_whoever_s_falls_first() -> void:
	var battle := _two(
		_team([&"plainmon", &"leafmon"], [&"splash"], 50),
		_team([&"flamon"], [&"splash"], 5),
		_team([&"aquamon"], [&"splash"], 5)
	)
	battle.start()
	battle.active(1, 0).hp = 0
	BattleEnd.check_over(battle)
	assert_str(battle.result).is_empty()
	battle.active(1, 1).hp = 0
	BattleEnd.check_over(battle)
	assert_str(battle.result).is_equal("won")


func test_lost_each_one_s_words() -> void:
	var battle := _two(
		_team([&"plainmon", &"leafmon"], [&"splash"], 5),
		_team([&"flamon"], [&"pound"], 100),
		_team([&"icemon"], [&"pound"], 100)
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var events: Array[WgBattleEvent] = battle.play_turn()
	while not battle.is_over():
		battle.choose(WgBattleChoice.use(0))
		battle.choose(WgBattleChoice.use(0))
		events = battle.play_turn()
	assert_str(battle.result).is_equal("lost")
	var said := World.said(events)
	assert_array(said.slice(said.find("trainer back"))).is_equal(
		["trainer back", "Amy won!", "Lou won!"]
	)
	assert_int(battle.prize).is_equal(0)


func test_a_lone_trainer_s_double_wins_the_money_of_both_its_places() -> void:
	var setup := WgBattleSetup.wild(
		_team([&"plainmon", &"leafmon"], [&"pound"], 100),
		_team([&"flamon"], [&"splash"], 5) + _team([&"icemon"], [&"splash"], 7)
	)
	setup.kind = &"trainer"
	setup.double = true
	setup.trainers.assign([_trainer("Twins", "Amy", 10)])
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	battle.config.random_min = 100
	battle.config.critical_rates.assign([0])
	var events := battle.start()
	assert_array(World.keys(events)).contains(["wg.battle.trainer.sent_out.two"])
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.choose(WgBattleChoice.use(0, 1, 1))
	events = battle.play_turn()
	assert_str(battle.result).is_equal("won")
	assert_array(World.keys(events)).contains(["wg.battle.trainer.defeated"])
	assert_int(battle.prize).is_equal(120)


func test_each_one_withdraws_its_own_by_its_name() -> void:
	var battle := _two(
		_team([&"plainmon", &"leafmon"], [&"splash"], 50),
		_team([&"flamon"], [&"splash"], 5),
		_team([&"icemon"], [&"splash"], 5)
	)
	battle.start()
	BattleTrainer.withdrew(battle, battle.active(1, 1))
	var said := _message(battle._take_events(), "wg.battle.trainer.withdrew")
	assert_dict(said.values).is_equal({"title": "Ace", "name": "Lou", "pokemon": "Icemon"})


## What Amy's Aquamon (knowing `known`, its mind at `level`) chooses
## against `own`, beside Lou's `beside`, over twenty seeds: each
## `[move, target side, target position]`. `fainted`: the player's at that
## place has fallen.
func _aims(own: Array, known: Array, beside: StringName, level: int, fainted := -1) -> Array:
	var aimed := []
	for seed in 20:
		var battle := _two(
			_team(own, [&"splash"], 50),
			_team([&"aquamon"], known, 50),
			_team([beside], [&"splash"], 50)
		)
		battle.setup.trainers[0].ai = level
		battle.start()
		if fainted >= 0:
			battle.active(0, fainted).hp = 0
		battle.seed_all(seed)
		var choice := BattleAi.choose(battle, battle.active(1, 0))
		aimed.append([choice.move, choice.target_side, choice.target_position])
	return aimed


func test_from_level_5_its_mind_aims_at_the_foe_its_move_weighs_most_on() -> void:
	# Water Gun weighs twice on Flamon, half on Leafmon beside it: level 5
	# always aims at Flamon, level 4 draws between the two.
	var both := [&"leafmon", &"flamon"]
	assert_bool(_aims(both, [&"water_gun"], &"icemon", 5).all(_at.bind([0, 1]))).is_true()
	var drawn := _aims(both, [&"water_gun"], &"icemon", 4)
	assert_bool(drawn.any(_at.bind([0, 0])) and drawn.any(_at.bind([0, 1]))).is_true()
	# The move weighs as on the foe it aims at: Water Gun on Flamon over
	# Tackle, whatever stands first.
	var water := _aims([&"flamon", &"leafmon"], [&"tackle", &"water_gun"], &"icemon", 5)
	assert_bool(water.all(func(each: Array) -> bool: return each == [1, 0, 0])).is_true()
	# Its own partner, weaker still to Water Gun, is never aimed at; nor a
	# foe that fell.
	var partner := _aims([&"plainmon", &"leafmon"], [&"water_gun"], &"flamon", 5)
	assert_bool(partner.all(_at.bind([0, 0]))).is_true()
	var fallen := _aims(both, [&"water_gun"], &"icemon", 5, 1)
	assert_bool(fallen.any(_at.bind([0, 0]))).is_true()
	# Two it weighs the same: drawn between them.
	var same := _aims([&"plainmon", &"plainmon"], [&"water_gun"], &"icemon", 5)
	assert_bool(same.any(_at.bind([0, 0])) and same.any(_at.bind([0, 1]))).is_true()


## Whether `each` aims at the place `place` (`[side, position]`).
func _at(each: Array, place: Array) -> bool:
	return each.slice(1) == place
