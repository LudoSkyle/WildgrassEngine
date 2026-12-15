extends GdUnitTestSuite

# Two trainers beside the player on the battle screen (feature 33, a
# triple): `start_trainer` with a `second_ally`, the wild with a second
# trainer named; their pictures, their words, their places. The logic:
# triple_battle_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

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


## A trainer registered as `id`: `title` `name`, its `species` at `level`.
func _trainer(id: StringName, title: String, name: String, species: Array, level := 2) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = id
	trainer.title = title
	trainer.name = name
	trainer.money = 10
	trainer.picture = _world.picture
	for each: StringName in species:
		trainer.party.append({"species": each, "level": level, "moves": [&"blast"]})
	_world.battles.trainers.register(trainer)
	return trainer


## The player's Plainmon, strong, using Blast on every foe at once.
func _party() -> void:
	_world.add_party([_world.make(&"plainmon", [&"blast"], 100)])
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])


## Records, at the first words, the allies' pictures (`[shown, place]`,
## the first's, the second's), then the places'
## Pokémon once three are out.
func _seen(seen: Array, places: Array) -> void:
	_world.opened = func(screen: WgBattleScreen) -> void:
		screen.said.connect(
			func(_text: String) -> void:
				if seen.is_empty():
					for path: NodePath in [screen.ally_sprite, screen.second_ally_sprite]:
						var sprite := screen.get_node(path) as Sprite2D
						seen.append([sprite.visible, sprite.position])
				if places.is_empty() and screen.battle.active(0, 2) != null:
					for position in 3:
						places.append(screen.battle.active(0, position).pokemon.species)
		)


func test_two_allies_beside_the_player_each_its_own_in_its_place() -> void:
	_trainer(&"amy", "Twins", "Amy", [&"flamon", &"birdmon", &"icemon"])
	var lou := _trainer(&"lou", "Ace", "Lou", [&"aquamon"], 100)
	var kim := _trainer(&"kim", "Kid", "Kim", [&"leafmon"], 100)
	_party()
	var seen := []
	var places := []
	var allies := []
	_seen(seen, places)
	var opened: Callable = _world.opened
	_world.opened = func(screen: WgBattleScreen) -> void:
		opened.call(screen)
		allies.append_array(screen.battle.setup.allies)
		allies.append(screen.battle.setup.triple)
	var options := {"ally": &"lou", "second_ally": &"kim"}
	var result := await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(&"amy", options)
	)
	assert_str(result).is_equal("won")
	assert_array(allies).is_equal([lou, kim, true])
	# A step right of the player's (58, 188) the first ally's, a step further
	# the second's.
	assert_array(seen).is_equal([[true, Vector2(118, 188)], [true, Vector2(178, 188)]])
	assert_array(places).is_equal([&"plainmon", &"aquamon", &"leafmon"])
	assert_array(_world.heard).contains(
		["Red sent out Plainmon!\nAce Lou sent out Aquamon!\nKid Kim sent out Leafmon!"]
	)


func test_beside_one_ally_the_second_s_picture_stays_hidden() -> void:
	_trainer(&"amy", "Twins", "Amy", [&"flamon", &"birdmon"])
	_trainer(&"lou", "Ace", "Lou", [&"aquamon"], 100)
	_party()
	var seen := []
	_seen(seen, [])
	var result := await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(&"amy", {"ally": &"lou"})
	)
	assert_str(result).is_equal("won")
	assert_array(seen.map(func(each: Array) -> bool: return each[0])).is_equal([true, false])


## A wild battle against Flamon and `others`, the `battle` config's wild
## allies the story's variables 36 and 38 at `first` and `second`.
func _wild_beside(first: int, second: int, others: Array) -> StringName:
	var rules := _world.battles.config()
	rules.wild_ally_variable = "variable_36"
	rules.wild_second_ally_variable = "variable_38"
	rules.wild_ally_format = "trainer_%d"
	_world.story.set_value(&"variable_36", first)
	_world.story.set_value(&"variable_38", second)
	var found := {"species": &"flamon", "level": 2, "others": []}
	for species: StringName in others:
		(found["others"] as Array).append({"species": species, "level": 2})
	return await _world.run(func() -> StringName: return await _world.battles.start_wild(found))


func test_in_the_wild_two_allies_named_fight_three_beside_the_player() -> void:
	var lou := _trainer(&"trainer_5", "Ace", "Lou", [&"aquamon"], 100)
	var kim := _trainer(&"trainer_6", "Kid", "Kim", [&"leafmon"], 100)
	_party()
	var allies := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		allies.append_array(screen.battle.setup.allies)
		allies.append(screen.battle.setup.triple)
	assert_str(await _wild_beside(5, 6, [&"birdmon", &"icemon"])).is_equal("won")
	assert_array(allies).is_equal([lou, kim, true])
	assert_array(_world.heard).contains(
		["Red sent out Plainmon!\nAce Lou sent out Aquamon!\nKid Kim sent out Leafmon!"]
	)


func test_in_the_wild_the_second_ally_alone_or_two_foes_the_first_beside() -> void:
	var lou := _trainer(&"trainer_5", "Ace", "Lou", [&"aquamon"], 100)
	var kim := _trainer(&"trainer_6", "Kid", "Kim", [&"leafmon"], 100)
	_party()
	var allies := []
	_world.opened = func(screen: WgBattleScreen) -> void:
		allies.append(screen.battle.setup.allies.duplicate())
	# The second named alone: beside the player, as the reference's.
	assert_str(await _wild_beside(0, 6, [&"birdmon", &"icemon"])).is_equal("won")
	# None named first: nothing to log.
	(
		assert_array(_world.logged.filter(func(line: String) -> bool: return line.contains("ally")))
		. is_empty()
	)
	# Two foes, both named: one place beside the player, the first's.
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _wild_beside(5, 6, [&"birdmon"])).is_equal("won")
	assert_array(allies).is_equal([[kim], [lou]])
