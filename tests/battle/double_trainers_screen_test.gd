extends GdUnitTestSuite

# Trainers fighting double on the battle screen (feature 33, step 8):
# `start_trainer` with a second trainer (`with`), or one whose `double` is
# on; both pictures, each where its Pokémon will stand; their words; the
# money won. The logic: double_trainers_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var pound := WgMove.new()
	pound.id = &"pound"
	pound.name = "Pound"
	pound.type = &"normal"
	pound.category = WgMove.Category.PHYSICAL
	pound.power = 40
	pound.accuracy = 0
	pound.pp = 10
	pound.target = &"adjacent_pokemon"
	_world.moves.register(pound)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A trainer registered: `title` `name`, its `species` at level 2, its
## `money`.
func _trainer(title: String, name: String, species: Array, money: int) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = StringName(name.to_lower())
	trainer.title = title
	trainer.name = name
	trainer.money = money
	trainer.picture = _world.picture
	for id: StringName in species:
		trainer.party.append({"species": id, "level": 2, "moves": [&"tackle"]})
	_world.battles.trainers.register(trainer)
	return trainer


## The player's two, strong; Plainmon and Aquamon each choose Pound, the
## first at the first foe, the second at the second.
func _party() -> void:
	_world.add_party(
		[_world.make(&"plainmon", [&"pound"], 100), _world.make(&"aquamon", [&"pound"], 100)]
	)
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"]
	)


func _start(id: StringName, options := {}) -> StringName:
	return await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(id, options)
	)


func test_two_trainers_come_together_each_picture_where_its_pokemon_will_stand() -> void:
	_trainer("Twins", "Amy", [&"flamon"], 10)
	_trainer("Ace", "Lou", [&"birdmon"], 30)
	_party()
	var pictures := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.said.connect(
			func(text: String) -> void:
				if text.begins_with("You are challenged"):
					for path in screen.trainer_pictures:
						var sprite := screen.get_node(path) as Sprite2D
						pictures.append([sprite.visible, sprite.position])
					pictures.append([screen._anchor(1), screen._anchor(3)])
		)
	_world.bag.add_money(1000)
	assert_str(await _start(&"amy", {"with": &"lou"})).is_equal("won")
	assert_array(pictures).is_equal(
		[
			[true, Vector2(202, 133)],
			[true, Vector2(262, 143)],
			[Vector2(202, 133), Vector2(262, 143)]
		]
	)
	(
		assert_array(_world.heard)
		. contains(
			[
				"You are challenged by Twins Amy and Ace Lou!",
				# Sent together: one box, a line each, as the reference's.
				"Twins Amy sent out Flamon!\nAce Lou sent out Birdmon!",
				"You beat Twins Amy and Ace Lou!",
				"Red received $80 for winning!"
			]
		)
	)
	assert_int(_world.bag.money).is_equal(1080)


func test_a_lone_trainer_fighting_double_sends_its_first_two_together() -> void:
	var amy := _trainer("Twins", "Amy", [&"flamon", &"birdmon"], 10)
	amy.double = true
	_party()
	var pictures := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.said.connect(
			func(text: String) -> void:
				if text.begins_with("You are challenged"):
					for path in screen.trainer_pictures:
						var sprite := screen.get_node(path) as Sprite2D
						pictures.append([sprite.visible, sprite.position])
		)
	assert_str(await _start(&"amy")).is_equal("won")
	assert_array(pictures).is_equal([[true, WgBattleScreen.ANCHORS[1]], [false, Vector2(262, 143)]])
	assert_array(_world.heard).contains(
		[
			"You are challenged by Twins Amy!",
			"Twins Amy sent out Flamon and Birdmon!",
			"You defeated Twins Amy!",
			"Red received $40 for winning!"
		]
	)


func test_no_battle_beside_an_unknown_trainer_nor_one_with_no_pokemon() -> void:
	_trainer("Twins", "Amy", [&"flamon"], 10)
	_trainer("Ace", "Lou", [], 30)
	_party()
	assert_str(await _start(&"amy", {"with": &"nobody"})).is_empty()
	assert_str(await _start(&"amy", {"with": &"lou"})).is_empty()
	assert_object(_world.battle_screen()).is_null()
	assert_array(_world.fake_audio.played).is_empty()


func test_beside_an_ally_the_player_chooses_for_their_own_and_wins_with_it() -> void:
	# Amy alone would fight single: the ally makes it a double.
	_trainer("Twins", "Amy", [&"flamon", &"birdmon"], 10)
	var lou := _trainer("Ace", "Lou", [&"aquamon"], 0)
	lou.party[0]["level"] = 100
	lou.bag[&"x_attack"] = 1
	_world.add_party([_world.make(&"plainmon", [&"pound"], 100)])
	var bags := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		bags.append(screen.battle.setup.ally_bag.duplicate())
	# Plainmon alone chooses: FIGHT, Pound, the first foe.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _start(&"amy", {"ally": &"lou"})).is_equal("won")
	# The ally's bag, a copy of Lou's.
	assert_array(bags).is_equal([{&"x_attack": 1}])
	assert_array(_world.heard).contains(
		["Red sent out Plainmon!\nAce Lou sent out Aquamon!", "You defeated Twins Amy!"]
	)
	assert_int(_world.party.size()).is_equal(1)
	assert_str(await _start(&"amy", {"ally": &"nobody"})).is_empty()
