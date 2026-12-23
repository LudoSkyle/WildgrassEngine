extends GdUnitTestSuite

# Revival Blessing on the battle screen (spec BTL-310): the party screen,
# which can't be left, asks the player whom to revive.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var revives := {"accuracy": 0, "target": &"user", "effect": &"revival_blessing"}
	_world._move(&"revival_blessing", &"normal", WgMove.Category.STATUS, 0, revives)
	var known := [&"revival_blessing", &"tackle"]
	var team: Array[WgPokemon] = [_world.make(&"plainmon", known, 100)]
	for species: StringName in [&"aquamon", &"flamon"]:
		team.append(_world.make(species, [&"tackle"], 100))
		team.back().hp = 0
	_world.add_party(team)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _fight() -> WgBattle:
	return _world.wild(_world.make(&"leafmon", [&"swords_dance"], 5))


func test_the_player_chooses_a_fainted_one_on_the_party_screen() -> void:
	(
		_world
		. inputs
		. assign(
			[
				"ui_accept",
				"ui_accept",
				# It can't be left; its user, standing, is refused, said.
				"ui_cancel",
				"ui_accept",
				"ui_accept",
				# The second, then the foe knocked out.
				"ui_right",
				"ui_accept",
				"ui_accept",
				"ui_right",
				"ui_accept",
			]
		)
	)
	assert_str(await _world.play(_fight())).is_equal(&"won")
	assert_int(_world.boxed.size()).is_equal(1)
	assert_array(_world.inputs).is_empty()
	@warning_ignore("integer_division")
	assert_int(_world.party.at(1).hp).is_equal(_world.party.at(1).max_hp() / 2)
	assert_int(_world.party.at(2).hp).is_equal(0)


func test_the_party_screen_notes_who_can_be() -> void:
	_world.inputs.assign(["ui_accept", "ui_accept"])
	_world.stop_on = WgPartyScreen
	await _world.play(_fight())
	var opened := _world.screens.top() as WgPartyScreen
	assert_bool(opened.leave).is_false()
	for index: int in 3:
		assert_bool(str(opened.refusal.call(index)).is_empty()).is_equal(index > 0)


func test_with_no_party_screen_the_first_fainted_is_revived() -> void:
	_world.screens.register(&"party", "")
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_right", "ui_accept"])
	assert_str(await _world.play(_fight())).is_equal(&"won")
	assert_int(_world.party.at(1).hp).is_greater(0)
	assert_int(_world.party.at(2).hp).is_equal(0)


func test_a_screen_freed_as_it_asks_lets_its_battle_go() -> void:
	_world.inputs.assign(["ui_accept", "ui_accept"])
	_world.stop_on = WgPartyScreen
	var battle := _fight()
	var kept: WeakRef = weakref(battle)
	await _world.play(battle)
	assert_str(battle.needs()["kind"]).is_equal("revive")
	battle = null
	_world.root.free()
	_world.root = Node2D.new()
	add_child(_world.root)
	assert_object(kept.get_ref()).is_null()
