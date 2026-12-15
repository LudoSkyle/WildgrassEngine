extends GdUnitTestSuite

# Three trainers against the player in the logic (feature 33, a triple):
# each sends its own to its place, the three challenge and are beaten
# together, the money of the three places; a lone trainer of three. On the
# screen: triple_trainers_screen_test.gd.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var blast := WgMove.new()
	blast.id = &"blast"
	blast.name = "Blast"
	blast.type = &"normal"
	blast.category = WgMove.Category.PHYSICAL
	blast.power = 40
	blast.accuracy = 0
	blast.pp = 10
	blast.target = &"all_foe"
	_world.moves.register(blast)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _trainer(title: String, name: String, money := 10) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = StringName(name.to_lower())
	trainer.title = title
	trainer.name = name
	trainer.money = money
	trainer.won_text = "%s lost!" % name
	return trainer


func _team(species: Array, known: Array, level: int) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known, level))
	return made


## `parties` of Amy, Lou and Kim (or Amy alone, one party) against `own`, a
## triple.
func _triple(own: Array, parties: Array) -> WgBattle:
	var foes := []
	for party: Array in parties:
		foes.append_array(party)
	var setup := WgBattleSetup.wild(own, foes)
	setup.kind = &"trainer"
	setup.triple = true
	setup.player = "Red"
	var all := [
		_trainer("Twins", "Amy", 10), _trainer("Ace", "Lou", 20), _trainer("Kid", "Kim", 30)
	]
	setup.trainers.assign(all.slice(0, parties.size()))
	for index in parties.size():
		setup.trainer_bags.append({})
		for _each: Variant in parties[index]:
			setup.trainer_indexes[1].append(index)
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


## The player's three use Blast: every foe hit at once.
func _blast_all(battle: WgBattle) -> Array[WgBattleEvent]:
	for _each in 3:
		battle.choose(WgBattleChoice.use(0))
	return battle.play_turn()


func test_three_challenge_together_then_each_sends_its_first_to_its_place() -> void:
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"splash"], 50),
		[
			_team([&"flamon", &"aquamon"], [&"splash"], 5),
			_team([&"icemon"], [&"splash"], 5),
			_team([&"birdmon"], [&"splash"], 5)
		]
	)
	var events := battle.start()
	(
		assert_array(World.said(events).slice(0, 9))
		. is_equal(
			[
				"trainer in",
				"wg.battle.trainer.challenge.three",
				"trainer out",
				"send_out flamon",
				"send_out icemon",
				"send_out birdmon",
				"wg.battle.trainer.sent_out",
				"wg.battle.trainer.sent_out",
				"wg.battle.trainer.sent_out",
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
				"third_title": "Kid",
				"third_name": "Kim",
			}
		)
	)
	assert_dict(events[8].values).is_equal({"title": "Kid", "name": "Kim", "pokemon": "Birdmon"})
	# One box: each line under the one before.
	assert_array([events[6].what, events[7].what, events[8].what]).is_equal(
		[&"", &"joined", &"joined"]
	)
	var owners := []
	for position in 3:
		owners.append(battle.active(1, position).trainer_index)
	assert_array(owners).is_equal([0, 1, 2])


func test_beaten_together_each_one_defeated_in_one_box_then_the_money_of_three_places() -> void:
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"blast"], 100),
		[
			_team([&"flamon"], [&"splash"], 5),
			_team([&"icemon"], [&"splash"], 6),
			_team([&"birdmon"], [&"splash"], 7)
		]
	)
	battle.start()
	var events := _blast_all(battle)
	assert_str(battle.result).is_equal("won")
	var said := World.said(events)
	assert_array(said.slice(said.find("trainer back"))).is_equal(
		[
			"trainer back",
			"wg.battle.trainer.defeated",
			"wg.battle.trainer.defeated",
			"wg.battle.trainer.defeated",
			"Amy lost!",
			"Lou lost!",
			"Kim lost!",
			"wg.battle.trainer.prize"
		]
	)
	var lines := []
	for event in events:
		if event.key == "wg.battle.trainer.defeated":
			lines.append([event.values["name"], event.what])
	assert_array(lines).is_equal([["Amy", &""], ["Lou", &"joined"], ["Kim", &"joined"]])
	# 10 × 5, 20 × 6, 30 × 7.
	assert_int(battle.prize).is_equal(380)


func test_a_lone_trainer_of_three_sends_its_three_together_and_wins_the_money_of_three() -> void:
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"blast"], 100),
		[_team([&"flamon", &"icemon", &"aquamon", &"leafmon"], [&"splash"], 5)]
	)
	var events := battle.start()
	assert_array(World.keys(events)).contains(
		["wg.battle.trainer.challenge", "wg.battle.trainer.sent_out.three"]
	)
	(
		assert_dict(_message(events, "wg.battle.trainer.sent_out.three").values)
		. is_equal(
			{
				"title": "Twins",
				"name": "Amy",
				"pokemon": "Flamon",
				"other": "Icemon",
				"third": "Aquamon",
			}
		)
	)
	events = _blast_all(battle)
	# Its fourth comes to the first place fallen.
	assert_object(battle.active(1, 0).pokemon.species).is_equal(&"leafmon")
	events = _blast_all(battle)
	assert_str(battle.result).is_equal("won")
	assert_array(World.keys(events)).contains(["wg.battle.trainer.defeated"])
	# The Pokémon last at each place: 10 × 5, three times.
	assert_int(battle.prize).is_equal(150)


func test_a_lone_trainer_of_three_with_two_leaves_its_third_place_empty() -> void:
	var battle := _triple(
		_team([&"plainmon", &"leafmon", &"birdmon"], [&"blast"], 100),
		[_team([&"flamon", &"icemon"], [&"splash"], 5)]
	)
	var events := battle.start()
	assert_array(World.keys(events)).contains(["wg.battle.trainer.sent_out.two"])
	assert_object(battle.active(1, 2)).is_null()
	_blast_all(battle)
	assert_str(battle.result).is_equal("won")
	assert_int(battle.prize).is_equal(100)
