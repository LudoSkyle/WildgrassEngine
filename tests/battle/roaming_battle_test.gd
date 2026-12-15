extends GdUnitTestSuite

# A roaming Pokémon's battle (`Wildgrass.encounters.roaming`) on the battle
# screen, as the reference's: it runs away, keeping the HP the battle left
# it; fainted, it roams no more. Roaming itself: tests/wild/roaming_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World
var _roamer: WgRoamer


func before_test() -> void:
	_world = World.new(self)
	_world.encounters.start = _world.battles.start_wild
	_world.maps.current_id = &"route_5"
	_world.battles.config().critical_rates.assign([0])
	var foe := _world.make(&"flamon", [&"tackle"], 50)
	_roamer = _world.encounters.roaming.add(foe, [&"route_5", &"route_20"])
	_roamer.map = &"route_5"


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _meet() -> StringName:
	var found := _world.encounters.roamer_of(_roamer, &"grass")
	return await _world.run(
		func() -> StringName:
			await _world.encounters.meet(found)
			return &"met"
	)


func test_it_runs_away_keeping_the_hp_the_battle_left_it() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	var told: Array[StringName] = []
	_world.encounters.roaming.fought.connect(
		func(_fought: WgRoamer, result: StringName) -> void: told.append(result)
	)
	_world.inputs.assign(["ui_accept", "ui_accept"])
	await _meet()
	assert_array(_world.heard.slice(-2)).is_equal(
		["Plainmon used Tackle!", "The wild Flamon fled from battle!"]
	)
	assert_array(told).is_equal([&"foe_fled"])
	var hp := _roamer.pokemon.hp
	assert_int(hp).is_less(_roamer.pokemon.max_hp())
	assert_array(_world.encounters.roaming.all()).contains_exactly([_roamer])
	assert_str(_roamer.map).is_equal("route_20")
	# The next battle starts it with that HP.
	_world.heard.clear()
	_world.inputs.assign(["ui_accept", "ui_accept"])
	await _meet()
	assert_int(_roamer.pokemon.hp).is_less(hp)


func test_fainted_it_roams_no_more() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_roamer.pokemon.hp = 1
	_world.inputs.assign(["ui_accept", "ui_accept"])
	await _meet()
	assert_array(_world.heard).contains(["The wild Flamon fainted!"])
	assert_array(_world.encounters.roaming.all()).is_empty()
