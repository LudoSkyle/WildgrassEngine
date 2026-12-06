extends GdUnitTestSuite

# The boxes (feature 33, step 4): where a Pokémon goes when the party is
# full, as the reference's storage; their names, the stored flag, the save.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.boxes.config().count = 2
	_world.boxes.config().size = 2


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _fill_party() -> void:
	for index in _world.party.config().size:
		_world.party.add(_world.make(&"plainmon"))


func test_stored_in_the_current_box_then_the_next_with_room_then_a_new_one() -> void:
	var made: Array[WgPokemon] = []
	for index in 5:
		made.append(_world.make(&"aquamon"))
	(
		assert_array(made.map(func(pokemon: WgPokemon) -> int: return _world.boxes.store(pokemon)))
		. is_equal([0, 0, 1, 1, 2])
	)
	assert_int(_world.boxes.count()).is_equal(3)
	assert_object(_world.boxes.at(1, 0)).is_same(made[2])
	assert_int(_world.boxes.current).is_equal(2)
	# Room again in the first: the current one first.
	_world.boxes.take(0, 1)
	assert_int(_world.boxes.store(_world.make(&"aquamon"))).is_equal(2)
	_world.boxes.current = 1
	assert_int(_world.boxes.store(_world.make(&"aquamon"))).is_equal(0)


func test_none_stored_once_full_if_the_boxes_do_not_grow() -> void:
	_world.boxes.config().grows = false
	for index in 4:
		assert_bool(_world.boxes.can_store()).is_true()
		_world.boxes.store(_world.make(&"aquamon"))
	assert_bool(_world.boxes.can_store()).is_false()
	assert_int(_world.boxes.store(_world.make(&"aquamon"))).is_equal(-1)


func test_a_stored_pokemon_is_healed_unless_the_config_says_not() -> void:
	var hurt := _world.make(&"aquamon")
	hurt.hp = 1
	hurt.status = &"burn"
	_world.boxes.store(hurt)
	assert_array([hurt.hp, hurt.status]).is_equal([hurt.max_hp(), &""])
	_world.boxes.config().heal_stored = false
	var kept := _world.make(&"aquamon")
	kept.hp = 1
	_world.boxes.store(kept)
	assert_int(kept.hp).is_equal(1)


func test_names_the_config_s_then_box_and_its_number() -> void:
	_world.boxes.config().names.assign(["Fire", ""])
	assert_str(_world.boxes.name(0)).is_equal("Fire")
	assert_str(_world.boxes.name(1)).is_equal("Box 2")
	assert_str(_world.boxes.name(4)).is_equal("Box 5")


func test_the_party_receives_while_it_has_room_then_the_boxes_the_flag_says_where() -> void:
	_world.party.config().stored_flag = "stored"
	var first := _world.make(&"aquamon")
	assert_dict(_world.party.receive(first)).is_equal({"where": &"party", "box": -1})
	assert_bool(_world.story.has(&"stored")).is_false()
	_fill_party()
	var boxed := _world.make(&"leafmon")
	assert_dict(_world.party.receive(boxed)).is_equal({"where": &"box", "box": 0})
	assert_bool(_world.story.has(&"stored")).is_true()
	assert_bool(_world.pokedex.is_caught(&"leafmon")).is_true()
	_world.boxes.config().grows = false
	for index in 3:
		_world.party.receive(_world.make(&"aquamon"))
	assert_bool(_world.party.can_receive()).is_false()
	assert_dict(_world.party.receive(_world.make(&"aquamon"))).is_equal(
		{"where": &"none", "box": -1}
	)


func test_the_current_box_written_to_its_story_value() -> void:
	_world.boxes.config().current_value = "box"
	_world.boxes.store(_world.make(&"aquamon"))
	_world.boxes.store(_world.make(&"aquamon"))
	_world.boxes.store(_world.make(&"aquamon"))
	assert_int(int(_world.story.value(&"box"))).is_equal(1)


func test_saved_and_restored_each_pokemon_made_when_asked_for() -> void:
	var stored := _world.make(&"aquamon")
	stored.nickname = "Bubbles"
	_world.boxes.store(stored)
	_world.boxes.store(_world.make(&"leafmon"))
	_world.boxes.store(_world.make(&"flamon"))
	var saved := _world.boxes.state()
	_world.boxes.reset()
	assert_object(_world.boxes.at(0, 0)).is_null()
	_world.boxes.restore(saved)
	assert_int(_world.boxes.current).is_equal(1)
	assert_int(_world.boxes.filled(0)).is_equal(2)
	# Not made until asked for.
	assert_bool(_world.boxes._boxes[0]["slots"][0] is Dictionary).is_true()
	var back := _world.boxes.at(0, 0)
	assert_array([back.species, back.nickname]).is_equal([&"aquamon", "Bubbles"])
	assert_object(_world.boxes.at(0, 0)).is_same(back)
	assert_object(back.species_data()).is_not_null()
