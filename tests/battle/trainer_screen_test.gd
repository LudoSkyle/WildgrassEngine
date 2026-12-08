extends GdUnitTestSuite

# A trainer's battle started and played on the battle screen (feature 33,
# steps 7a, 7b): `Wildgrass.battles.start_trainer`, what it refuses, its words
# heard, the money won and lost, a battle that may be lost.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Joey, its party one Flamon of `level`, registered.
func _joey(level: int, money := 10) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = &"joey"
	trainer.title = "Youngster"
	trainer.name = "Joey"
	trainer.money = money
	trainer.won_text = "My Flamon!"
	trainer.lost_text = "Too easy!"
	trainer.party.assign([{"species": &"flamon", "level": level, "moves": [&"tackle"]}])
	_world.battles.trainers.register(trainer)
	return trainer


## Starts Joey's battle, `options` given, and plays it to its end.
func _start(options := {}) -> StringName:
	return await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(&"joey", options)
	)


func test_won_its_words_heard_and_its_money_in_the_bag() -> void:
	_joey(5, 10)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.bag.add_money(1000)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	# The challenge is said as the screen opens, before the world listens:
	# trainer_battle_test.gd has it.
	assert_array(_world.heard).contains(
		[
			"Youngster Joey sent out Flamon!",
			"You defeated Youngster Joey!",
			"My Flamon!",
			"Red received $50 for winning!"
		]
	)
	assert_int(_world.bag.money).is_equal(1050)


func test_its_trainer_uses_an_item_of_a_copy_of_its_bag_each_battle() -> void:
	var joey := _joey(5, 10)
	joey.ai = 4
	joey.bag[&"x_attack"] = 1
	var item := WgItem.new()
	item.id = &"x_attack"
	item.kind = &"stat_boost"
	item.name = "X Attack"
	item.battle_usable = true
	item.data = {"stat": &"attack", "count": 2}
	_world.items.register(item)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	assert_array(_world.heard).contains(["Joey used X Attack."])
	assert_dict(joey.bag).is_equal({&"x_attack": 1})


func test_the_money_won_stops_at_the_bag_s_most() -> void:
	_joey(5, 10)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var most := _world.bag.config().max_money
	_world.bag.add_money(most - 20)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("won")
	assert_int(_world.bag.money).is_equal(most)


func test_lost_its_text_then_the_player_gives_money_to_the_winner_and_blacks_out() -> void:
	_joey(100)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.bag.add_money(1000)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start()).is_equal("lost")
	assert_array(_world.heard.slice(-4)).is_equal(
		[
			"Too easy!",
			"Red has no more Pokémon that can fight!",
			"Red gave $40 to the winner...",
			"Red blacked out!"
		]
	)
	assert_int(_world.bag.money).is_equal(960)


func test_lost_when_it_may_be_its_text_alone_nothing_taken() -> void:
	_joey(100)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	_world.bag.add_money(1000)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start({"can_lose": true})).is_equal("lost")
	assert_str(_world.heard.back()).is_equal("Too easy!")
	assert_int(_world.bag.money).is_equal(1000)
	assert_int(_world.party.at(0).hp).is_equal(0)


func test_no_battle_against_an_unknown_trainer_one_with_no_pokemon_nor_with_no_able_party() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	assert_str(await _world.battles.start_trainer(&"nobody")).is_empty()
	var joey := _joey(5)
	joey.party.assign([{"species": &"nobodymon", "level": 5}])
	assert_str(await _world.battles.start_trainer(&"joey")).is_empty()
	_joey(5)
	_world.party.at(0).hp = 0
	assert_str(await _world.battles.start_trainer(&"joey")).is_empty()
	assert_object(_world.battle_screen()).is_null()
	assert_array(_world.fake_audio.played).is_empty()
