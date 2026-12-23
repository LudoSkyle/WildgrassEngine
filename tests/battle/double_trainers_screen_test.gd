extends GdUnitTestSuite

# Trainers fighting double on the battle screen (feature 33, step 8):
# `start_trainer` with a second trainer (`with`), or one whose `double` is
# on; both pictures, each where its Pokémon will stand; their words; the
# money won. The logic: double_trainers_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")


## A trainer's own battle script.
class AmyScript:
	extends WgBattleScript


## Another's.
class LouScript:
	extends WgBattleScript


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


func test_two_trainers_battle_script_the_last_s_that_has_one() -> void:
	_trainer("Twins", "Amy", [&"flamon"], 10).battle_script = AmyScript
	_trainer("Ace", "Lou", [&"birdmon"], 30).battle_script = LouScript
	_trainer("Kid", "Max", [&"birdmon"], 30)
	var scripts := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		scripts.append(screen.battle.setup.battle_script)
	_party()
	assert_str(await _start(&"amy", {"with": &"lou"})).is_equal("won")
	_world.party.heal()
	_world.inputs.assign(
		["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"]
	)
	assert_str(await _start(&"amy", {"with": &"max"})).is_equal("won")
	assert_int(scripts.size()).is_equal(2)
	assert_bool(scripts[0] is LouScript).is_true()
	assert_bool(scripts[1] is AmyScript).is_true()


func test_two_trainers_come_together_each_picture_at_a_third_of_the_screen() -> void:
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
		)
	_world.bag.add_money(1000)
	assert_str(await _start(&"amy", {"with": &"lou"})).is_equal("won")
	(
		assert_array(pictures)
		. is_equal(
			[
				# At the screen's thirds, in the middle of the band.
				[true, Vector2(106, 119)],
				[true, Vector2(212, 119)],
				[false, Vector2.ZERO]
			]
		)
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
	# One artwork, in the middle.
	assert_array(pictures).is_equal(
		[[true, Vector2(160, 119)], [false, Vector2.ZERO], [false, Vector2.ZERO]]
	)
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


func test_an_ally_that_may_win_alone_wins_once_the_player_s_last_is_down() -> void:
	_trainer("Twins", "Amy", [&"flamon", &"birdmon"], 10)
	var lou := _trainer("Ace", "Lou", [&"aquamon"], 0)
	lou.party[0]["level"] = 100
	var own := _world.make(&"plainmon", [&"splash"], 100)
	# Down to poison at the first turn's end, having knocked out no one; no
	# other to send.
	own.hp = 1
	own.status = &"poison"
	_world.add_party([own])
	# The party balls show each time the player is to choose.
	var asked := [0]
	_world.opened = func(screen: WgBattleScreen) -> void:
		var balls := screen.get_node(^"PartyBalls") as Control
		balls.visibility_changed.connect(func() -> void: asked[0] += 1 if balls.visible else 0)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _start(&"amy", {"ally": &"lou", "ally_can_win": true})).is_equal("won")
	assert_int(own.hp).is_equal(0)
	# Asked at the first turn only; never once its Pokémon was down.
	assert_int(asked[0]).is_equal(1)
	assert_array(_world.heard).contains(["You defeated Twins Amy!"])


func test_beside_an_ally_the_player_chooses_for_their_own_and_wins_with_it() -> void:
	# Amy alone would fight single: the ally makes it a double.
	_trainer("Twins", "Amy", [&"flamon", &"birdmon"], 10)
	var lou := _trainer("Ace", "Lou", [&"aquamon"], 0)
	lou.party[0]["level"] = 100
	lou.bag[&"x_attack"] = 1
	_world.add_party([_world.make(&"plainmon", [&"pound"], 100)])
	var bags := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		bags.append(screen.battle.setup.ally_bags[0].duplicate())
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


## Two wild foes at level 2 as an encounter brings them, the trainer the
## variable names beside the player.
func _wild_beside(value: int, found := {}) -> StringName:
	var rules := _world.battles.config()
	rules.wild_ally_variable = "variable_36"
	rules.wild_ally_format = "trainer_%d"
	_world.story.set_value(&"variable_36", value)
	var pair := {"species": &"flamon", "level": 2, "others": [{"species": &"birdmon", "level": 2}]}
	pair.merge(found, true)
	return await _world.run(func() -> StringName: return await _world.battles.start_wild(pair))


## Ace Lou registered as `id`, an Aquamon at level 100.
func _lou_as(id: StringName) -> WgTrainer:
	var lou := WgTrainer.new()
	lou.id = id
	lou.title = "Ace"
	lou.name = "Lou"
	lou.picture = _world.picture
	lou.party.append({"species": &"aquamon", "level": 100, "moves": [&"pound"]})
	_world.battles.trainers.register(lou)
	return lou


func test_beside_an_ally_in_the_wild_its_trainer_named_by_a_variable() -> void:
	var lou := _lou_as(&"trainer_5")
	_world.add_party([_world.make(&"plainmon", [&"pound"], 100)])
	var allies := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		allies.append_array(screen.battle.setup.allies)
	# Plainmon alone chooses: FIGHT, Pound, the first foe.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _wild_beside(5)).is_equal("won")
	assert_array(allies).is_equal([lou])
	assert_array(_world.heard).contains(["Red sent out Plainmon!\nAce Lou sent out Aquamon!"])
	assert_int(_world.party.size()).is_equal(1)


func test_no_ally_in_the_wild_for_0_one_foe_or_an_unknown_trainer() -> void:
	_lou_as(&"trainer_5")
	_world.add_party([_world.make(&"plainmon", [&"pound"], 100)])
	var allies := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		allies.append_array(screen.battle.setup.allies)
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _wild_beside(0)).is_equal("won")
	_world.inputs.assign(["ui_accept", "ui_accept"])
	assert_str(await _wild_beside(5, {"others": []})).is_equal("won")
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _wild_beside(7)).is_equal("won")
	assert_array(allies).is_empty()
	assert_array(_world.logged).contains(
		["WARN no ally in the wild: trainer_7 unknown or with no Pokémon"]
	)
	assert_array(_world.logged).not_contains(
		["WARN no ally in the wild: trainer_0 unknown or with no Pokémon"]
	)
