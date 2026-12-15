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


func test_fifteen_boxes_of_thirty_and_sixteen_wallpapers_by_default() -> void:
	var defaults := WgBoxesConfig.new()
	assert_array([defaults.count, defaults.size, defaults.wallpapers]).is_equal([15, 30, 16])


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
	assert_int(_world.pokedex.times_caught(&"leafmon")).is_equal(1)
	_world.boxes.config().grows = false
	for index in 3:
		_world.party.receive(_world.make(&"aquamon"))
	assert_bool(_world.party.can_receive()).is_false()
	assert_dict(_world.party.receive(_world.make(&"aquamon"))).is_equal(
		{"where": &"none", "box": -1}
	)


func test_the_party_stores_in_a_box_while_it_has_room_the_flag_set_the_pokedex_told() -> void:
	_world.party.config().stored_flag = "stored"
	assert_int(_world.party.store(_world.make(&"leafmon"))).is_equal(0)
	assert_int(_world.party.size()).is_equal(0)
	assert_object(_world.boxes.at(0, 0).species).is_equal(&"leafmon")
	assert_bool(_world.story.has(&"stored")).is_true()
	assert_bool(_world.pokedex.is_caught(&"leafmon")).is_true()
	var egg := _world.make(&"flamon")
	egg.steps_left = 10
	assert_int(_world.party.store(egg)).is_equal(0)
	assert_bool(_world.pokedex.is_caught(&"flamon")).is_false()
	assert_int(_world.party.store(null)).is_equal(-1)
	_world.story.clear_flag(&"stored")
	_world.boxes.config().grows = false
	while _world.boxes.can_store():
		_world.boxes.store(_world.make(&"aquamon"))
	assert_int(_world.party.store(_world.make(&"aquamon"))).is_equal(-1)
	assert_bool(_world.story.has(&"stored")).is_false()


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


func test_put_fills_an_empty_place_healed_and_refuses_a_taken_one_or_none() -> void:
	var hurt := _world.make(&"aquamon")
	hurt.hp = 1
	assert_bool(_world.boxes.put(1, 1, hurt)).is_true()
	assert_object(_world.boxes.at(1, 1)).is_same(hurt)
	assert_int(hurt.hp).is_equal(hurt.max_hp())
	var other := _world.make(&"leafmon")
	assert_bool(_world.boxes.put(1, 1, other)).is_false()
	assert_bool(_world.boxes.put(1, 2, other)).is_false()
	assert_bool(_world.boxes.put(2, 0, other)).is_false()
	assert_bool(_world.boxes.put(-1, 0, other)).is_false()
	assert_bool(_world.boxes.put(0, 0, null)).is_false()
	assert_int(_world.boxes.filled(0) + _world.boxes.filled(1)).is_equal(1)


func test_swap_exchanges_two_places_empty_ones_too_and_refuses_none() -> void:
	var first := _world.make(&"aquamon")
	var second := _world.make(&"leafmon")
	_world.boxes.put(0, 0, first)
	_world.boxes.put(1, 1, second)
	var signalled := [0]
	_world.boxes.changed.connect(func() -> void: signalled[0] += 1)
	assert_bool(_world.boxes.swap(0, 0, 1, 1)).is_true()
	assert_array([_world.boxes.at(0, 0), _world.boxes.at(1, 1)]).is_equal([second, first])
	assert_bool(_world.boxes.swap(0, 0, 0, 1)).is_true()
	assert_array([_world.boxes.at(0, 0), _world.boxes.at(0, 1)]).is_equal([null, second])
	assert_bool(_world.boxes.swap(0, 1, 0, 2)).is_false()
	assert_bool(_world.boxes.swap(0, 1, 2, 0)).is_false()
	assert_int(signalled[0]).is_equal(2)


func test_a_box_renamed_shows_its_name_and_empty_gives_back_the_config_s() -> void:
	_world.boxes.config().names.assign(["Fire"])
	_world.boxes.rename(0, "Team")
	_world.boxes.rename(1, "Spare")
	_world.boxes.rename(2, "None")
	assert_array([_world.boxes.name(0), _world.boxes.name(1)]).is_equal(["Team", "Spare"])
	assert_int(_world.boxes.count()).is_equal(2)
	_world.boxes.rename(0, "")
	assert_str(_world.boxes.name(0)).is_equal("Fire")


func test_a_new_game_s_box_starts_on_its_number_s_wallpaper_wrapping_an_added_one_on_the_first(
) -> void:
	_world.boxes.config().count = 3
	_world.boxes.config().wallpapers = 2
	(
		assert_array(
			[_world.boxes.wallpaper(0), _world.boxes.wallpaper(1), _world.boxes.wallpaper(2)]
		)
		. is_equal([1, 2, 1])
	)
	_world.boxes.store(_world.make(&"aquamon"))
	assert_int(_world.boxes.wallpaper(1)).is_equal(2)
	assert_int(_world.boxes.add_box()).is_equal(3)
	assert_array([_world.boxes.wallpaper(3), _world.boxes.wallpaper(4)]).is_equal([1, 0])
	assert_bool(_world.boxes.set_wallpaper(0, 2)).is_true()
	assert_int(_world.boxes.wallpaper(0)).is_equal(2)
	assert_bool(_world.boxes.set_wallpaper(0, 3)).is_false()
	assert_bool(_world.boxes.set_wallpaper(0, 0)).is_false()
	assert_bool(_world.boxes.set_wallpaper(4, 1)).is_false()


func test_a_box_added_comes_last_named_as_given_and_one_grown_on_the_first_wallpaper() -> void:
	assert_int(_world.boxes.add_box("Extra")).is_equal(2)
	assert_array([_world.boxes.count(), _world.boxes.name(2)]).is_equal([3, "Extra"])
	assert_int(_world.boxes.add_box()).is_equal(3)
	assert_str(_world.boxes.name(3)).is_equal("Box 4")
	for index in 9:
		_world.boxes.store(_world.make(&"aquamon"))
	assert_int(_world.boxes.count()).is_equal(5)
	assert_int(_world.boxes.wallpaper(4)).is_equal(1)


func test_only_an_empty_box_is_removed_never_the_last_the_current_one_kept() -> void:
	_world.boxes.config().count = 4
	_world.boxes.put(1, 0, _world.make(&"aquamon"))
	_world.boxes.rename(3, "Last")
	_world.boxes.current = 3
	assert_bool(_world.boxes.remove_box(1)).is_false()
	assert_bool(_world.boxes.remove_box(4)).is_false()
	assert_bool(_world.boxes.remove_box(2)).is_true()
	assert_array([_world.boxes.count(), _world.boxes.current]).is_equal([3, 2])
	assert_str(_world.boxes.name(2)).is_equal("Last")
	assert_bool(_world.boxes.remove_box(2)).is_true()
	assert_int(_world.boxes.current).is_equal(1)
	_world.boxes.current = 0
	assert_bool(_world.boxes.remove_box(0)).is_true()
	assert_array([_world.boxes.count(), _world.boxes.current]).is_equal([1, 0])
	assert_object(_world.boxes.at(0, 0)).is_not_null()
	_world.boxes.take(0, 0)
	assert_bool(_world.boxes.remove_box(0)).is_false()


func test_a_box_removed_before_the_current_one_or_never_used_keeps_the_others() -> void:
	_world.boxes.config().count = 4
	_world.boxes.current = 2
	assert_bool(_world.boxes.remove_box(0)).is_true()
	assert_array([_world.boxes.count(), _world.boxes.current]).is_equal([3, 1])
	assert_bool(_world.boxes.remove_box(2)).is_true()
	assert_int(_world.boxes.count()).is_equal(2)


func test_sorted_by_the_pokedex_then_species_then_form_packed_from_the_first_place() -> void:
	_world.species.find(&"leafmon").number = 1
	_world.species.find(&"flamon").number = 2
	var put: Array[WgPokemon] = [
		_world.make(&"aquamon"), _world.make(&"flamon"), _world.make(&"leafmon")
	]
	_world.boxes.config().size = 4
	_world.boxes.reset()
	_world.boxes.put(0, 3, put[0])
	_world.boxes.put(0, 1, put[1])
	_world.boxes.put(0, 2, put[2])
	_world.boxes.sort(0)
	var order := func(box: int) -> Array:
		return range(4).map(func(slot: int) -> WgPokemon: return _world.boxes.at(box, slot))
	assert_array(order.call(0)).is_equal([put[2], put[1], put[0], null])
	_world.boxes.sort(1)
	assert_int(_world.boxes.filled(1)).is_equal(0)


func test_sorting_every_box_packs_them_all_from_the_first_and_none_is_nothing() -> void:
	_world.boxes.sort_all()
	assert_int(_world.boxes.filled(0)).is_equal(0)
	_world.species.find(&"leafmon").number = 1
	var leaf := _world.make(&"leafmon")
	var aqua := _world.make(&"aquamon")
	var plain := _world.make(&"plainmon")
	_world.boxes.put(1, 1, aqua)
	_world.boxes.put(1, 0, plain)
	_world.boxes.put(0, 1, leaf)
	_world.boxes.sort_all()
	assert_array([_world.boxes.at(0, 0), _world.boxes.at(0, 1), _world.boxes.at(1, 0)]).is_equal(
		[leaf, aqua, plain]
	)
	assert_object(_world.boxes.at(1, 1)).is_null()


func test_names_wallpapers_and_the_count_are_saved_an_older_save_reads_as_before() -> void:
	_world.boxes.rename(1, "Spare")
	_world.boxes.set_wallpaper(1, 5)
	_world.boxes.add_box()
	_world.boxes.add_box()
	_world.boxes.remove_box(2)
	var saved := _world.boxes.state()
	_world.boxes.reset()
	assert_int(_world.boxes.count()).is_equal(2)
	_world.boxes.restore(saved)
	assert_array([_world.boxes.count(), _world.boxes.name(1), _world.boxes.wallpaper(1)]).is_equal(
		[3, "Spare", 5]
	)
	_world.boxes.remove_box(2)
	_world.boxes.remove_box(1)
	_world.boxes.restore(_world.boxes.state())
	assert_int(_world.boxes.count()).is_equal(1)
	var grown := {"name": "", "slots": []}
	_world.boxes.restore({"boxes": [grown, grown, grown], "current": 0})
	assert_int(_world.boxes.count()).is_equal(3)
	_world.boxes.restore({"boxes": [{"name": "Old", "slots": []}], "current": 0})
	assert_array([_world.boxes.count(), _world.boxes.name(0), _world.boxes.wallpaper(0)]).is_equal(
		[2, "Old", 1]
	)


func test_the_battle_boxes_hold_pokemon_apart_named_by_their_number() -> void:
	assert_int(_world.boxes.battle_count()).is_equal(0)
	assert_bool(_world.boxes.battle_put(0, 0, _world.make(&"aquamon"))).is_false()
	_world.boxes.config().battle_boxes = 2
	_world.boxes.config().battle_size = 4
	assert_array([_world.boxes.battle_count(), _world.boxes.battle_size()]).is_equal([2, 4])
	assert_str(_world.boxes.battle_name(1)).is_equal("#2")
	var hurt := _world.make(&"aquamon")
	hurt.hp = 1
	assert_bool(_world.boxes.battle_put(1, 3, hurt)).is_true()
	assert_object(_world.boxes.battle_at(1, 3)).is_same(hurt)
	assert_object(_world.boxes.battle_at(-1, 3)).is_null()
	assert_bool(_world.boxes.battle_put(0, 0, null)).is_false()
	assert_int(hurt.hp).is_equal(hurt.max_hp())
	var other := _world.make(&"leafmon")
	for place: Vector2i in [Vector2i(1, 3), Vector2i(1, 4), Vector2i(2, 0), Vector2i(-1, 0)]:
		assert_bool(_world.boxes.battle_put(place.x, place.y, other)).is_false()
	# Apart from the boxes.
	assert_int(_world.boxes.filled(1)).is_equal(0)
	assert_object(_world.boxes.at(1, 2)).is_null()
	assert_bool(_world.boxes.battle_swap(1, 3, 0, 0)).is_true()
	assert_array([_world.boxes.battle_at(0, 0), _world.boxes.battle_at(1, 3)]).is_equal(
		[hurt, null]
	)
	assert_bool(_world.boxes.battle_swap(0, 0, 0, 4)).is_false()
	assert_bool(_world.boxes.battle_swap(2, 0, 0, 0)).is_false()
	assert_object(_world.boxes.battle_take(0, 0)).is_same(hurt)
	assert_object(_world.boxes.battle_at(0, 0)).is_null()
	assert_object(_world.boxes.battle_take(0, 0)).is_null()


func test_the_battle_boxes_are_saved_an_older_save_has_them_empty() -> void:
	_world.boxes.config().battle_boxes = 2
	var kept := _world.make(&"aquamon")
	kept.nickname = "Bubbles"
	_world.boxes.battle_put(1, 1, kept)
	_world.boxes.current_battle = 1
	var saved := _world.boxes.state()
	_world.boxes.reset()
	assert_object(_world.boxes.battle_at(1, 1)).is_null()
	assert_int(_world.boxes.current_battle).is_equal(0)
	_world.boxes.restore(saved)
	assert_int(_world.boxes.current_battle).is_equal(1)
	var back := _world.boxes.battle_at(1, 1)
	assert_array([back.species, back.nickname]).is_equal([&"aquamon", "Bubbles"])
	_world.boxes.restore({"boxes": [], "current": 0})
	assert_object(_world.boxes.battle_at(1, 1)).is_null()
	assert_int(_world.boxes.current_battle).is_equal(0)
	# One shown past the battle boxes: the last.
	_world.boxes.restore({"battle": [], "battle_current": 5})
	assert_int(_world.boxes.current_battle).is_equal(1)


func test_battle_boxes_cannot_be_negative_nor_empty() -> void:
	var rules := WgBoxesConfig.new()
	var problems := rules.load_data({"battle_boxes": -1, "battle_size": 0}, "boxes")
	assert_int(problems.size()).is_equal(2)
	assert_array([rules.battle_boxes, rules.battle_size]).is_equal([0, 6])
