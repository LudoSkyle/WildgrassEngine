extends GdUnitTestSuite

# The mystery gifts received: whole or not at all, once a game, by a code, a
# script, or from a source of the game's.

const World := preload("res://tests/support/gift_world.gd")

var _world: World
var _gifts: WgMysteryGiftsService
var _source: World.TestSource


func before_test() -> void:
	_world = World.new(self)
	_gifts = _world.mystery_gifts
	_source = World.TestSource.new()


func after_test() -> void:
	_gifts.cancel()
	_world.root.free()
	_world.cleanup()


## How many Pokémon the party and the boxes hold.
func _held() -> int:
	var found := _world.party.size()
	for box in _world.boxes.count():
		found += _world.boxes.filled(box)
	return found


func _coded(id: String, code: String, parts := {}) -> Dictionary:
	return World.gift(id, {"code": World.Codes.fingerprint(id, code)}.merged(parts))


func test_a_gift_gives_its_items_its_pokemon_and_its_eggs() -> void:
	(
		_world
		. give(
			[
				(
					World
					. gift(
						"mix",
						{
							"title": {"en": "Hello", "fr": "Bonjour"},
							"items": [{"id": "potion", "count": 5}],
							"creatures":
							[{"id": "aquamon", "level": 12, "shiny": true, "item": "antidote"}],
							"eggs":
							[{"id": "schoolmon", "form": 1, "item": "antidote", "no_shiny": true}],
						}
					)
				)
			]
		)
	)
	var result := _gifts.receive(&"mix")
	assert_int(result.status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	assert_bool(result.is_received()).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(5)
	assert_int(_world.party.size()).is_equal(2)
	var given := _world.party.at(0)
	assert_array([given.species, given.level, given.is_shiny(), given.held_item]).is_equal(
		[&"aquamon", 12, true, &"antidote"]
	)
	assert_bool(given.caught_by_player).is_true()
	assert_str(given.trainer_name).is_equal("Red")
	var egg := _world.party.at(1)
	assert_array([egg.species, egg.form, egg.is_egg(), egg.egg_how, egg.held_item]).is_equal(
		[&"schoolmon", 1, true, &"received", &""]
	)
	var entry := {
		"id": "mix",
		"title": {"en": "Hello", "fr": "Bonjour"},
		"pokemon":
		[
			{"species": "aquamon", "form": 0, "shiny": true, "female": false, "egg": false},
			{"species": "schoolmon", "form": 1, "shiny": false, "female": false, "egg": true},
		],
		"items": [["potion", 5]],
	}
	assert_dict(result.gift).is_equal(entry)
	assert_array(_gifts.received()).is_equal([entry])


func test_a_gift_s_trainer_is_the_pokemon_s() -> void:
	_world.give(
		[
			World.gift(
				"oak", {"creatures": [{"id": "aquamon", "trainer_name": "Oak", "trainer_id": 7}]}
			)
		]
	)
	_gifts.receive(&"oak")
	var given := _world.party.at(0)
	assert_array([given.trainer_name, given.trainer_id, given.caught_by_player]).is_equal(
		["Oak", 7, false]
	)


func test_a_gift_s_items_count_for_quests_and_play_no_jingle() -> void:
	var quest := WgQuest.new()
	quest.id = &"heal"
	var objective := WgQuestObjective.new()
	objective.kind = &"obtain_item"
	objective.target = "potion"
	objective.amount = 2
	quest.objectives = [objective]
	_world.quests.register(quest)
	_world.quests.start(&"heal")
	var given: Array[StringName] = []
	_world.bag.given.connect(func(id: StringName, _count: int) -> void: given.append(id))
	_world.give([World.gift("two", {"items": [{"id": "potion", "count": 2}]})])
	_gifts.receive(&"two")
	assert_bool(_world.quests.is_finished(&"heal")).is_true()
	assert_array(given).is_empty()


func test_a_gift_is_received_once() -> void:
	_world.give([_coded("one", "SPRING"), World.gift("two")])
	assert_bool(_gifts.has_received(&"one")).is_false()
	assert_int(_gifts.receive(&"one").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	assert_int(_gifts.receive(&"one").status).is_equal(WgMysteryGiftResult.Status.ALREADY)
	assert_int((await _gifts.receive_code("spring")).status).is_equal(
		WgMysteryGiftResult.Status.ALREADY
	)
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	assert_int(_gifts.receive(&"two").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	(
		assert_array(_gifts.received().map(func(entry: Dictionary) -> String: return entry["id"]))
		. is_equal(["one", "two"])
	)


func test_a_handler_of_the_gift_cannot_take_it_again() -> void:
	_world.give([World.gift("one")])
	var again: Array[int] = []
	_world.bag.changed.connect(
		func(_id: StringName, _count: int) -> void: again.append(_gifts.receive(&"one").status)
	)
	_gifts.receive(&"one")
	assert_array(again).is_equal([WgMysteryGiftResult.Status.ALREADY])
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_an_unknown_gift_gives_nothing() -> void:
	var result := _gifts.receive(&"nothing")
	assert_int(result.status).is_equal(WgMysteryGiftResult.Status.UNKNOWN)
	assert_array([result.is_received(), result.is_saved, result.gift]).is_equal([false, false, {}])
	assert_str(str(_world.warnings())).contains("nothing")


func test_the_last_place_of_the_bag_is_enough_one_more_is_refused() -> void:
	_world.items.bag_config().max_count = 10
	# Two lines of one item are counted together.
	var six := {"items": [{"id": "potion", "count": 4}, {"id": "potion", "count": 2}]}
	_world.give(
		[World.gift("six", six), World.gift("mix", six.merged({"eggs": [{"id": "aquamon"}]}))]
	)
	_world.bag.add(&"potion", 5)
	assert_int(_gifts.receive(&"mix").status).is_equal(WgMysteryGiftResult.Status.NO_BAG_ROOM)
	assert_array([_world.bag.count(&"potion"), _held()]).is_equal([5, 0])
	assert_array(_gifts.received()).is_empty()
	_world.bag.remove(&"potion", 1)
	assert_int(_gifts.receive(&"six").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	assert_int(_world.bag.count(&"potion")).is_equal(10)
	# Refused before, it is still there.
	_world.bag.remove(&"potion", 6)
	assert_int(_gifts.receive(&"mix").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)


func test_an_item_not_consumed_fits_once() -> void:
	(
		_world
		. give(
			[
				World.gift("one", {"items": [{"id": "bicycle"}]}),
				World.gift("two", {"items": [{"id": "bicycle"}]}),
				World.gift("both", {"items": [{"id": "bicycle", "count": 2}]}),
			]
		)
	)
	assert_int(_gifts.receive(&"both").status).is_equal(WgMysteryGiftResult.Status.NO_BAG_ROOM)
	assert_int(_gifts.receive(&"one").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	assert_int(_gifts.receive(&"two").status).is_equal(WgMysteryGiftResult.Status.NO_BAG_ROOM)
	assert_int(_world.bag.count(&"bicycle")).is_equal(1)


func test_the_last_places_of_the_party_and_the_boxes_are_enough() -> void:
	_check_three_pokemon(3, WgMysteryGiftResult.Status.RECEIVED)


func test_one_place_too_few_for_the_pokemon_gives_nothing() -> void:
	_check_three_pokemon(2, WgMysteryGiftResult.Status.NO_POKEMON_ROOM)


func _check_three_pokemon(free: int, status: int) -> void:
	_world.leave_room(free)
	var before := _held()
	_world.give(
		[
			World.gift(
				"three",
				{
					"items": [{"id": "potion"}],
					"creatures": [{"id": "aquamon"}, {"id": "flamon"}],
					"eggs": [{"id": "leafmon"}]
				}
			)
		]
	)
	assert_int(_gifts.receive(&"three").status).is_equal(status)
	var is_given := status == WgMysteryGiftResult.Status.RECEIVED
	assert_int(_held()).is_equal(before + (3 if is_given else 0))
	assert_int(_world.bag.count(&"potion")).is_equal(1 if is_given else 0)
	assert_bool(_gifts.has_received(&"three")).is_equal(is_given)


func test_a_gift_spans_the_party_s_last_place_and_the_boxes() -> void:
	_world.leave_room(5)
	assert_int(_world.party.size()).is_equal(_world.party.config().size - 1)
	_world.give([World.gift("two", {"creatures": [{"id": "aquamon"}, {"id": "flamon"}]})])
	assert_int(_gifts.receive(&"two").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	assert_str(_world.party.at(_world.party.size() - 1).species).is_equal("aquamon")
	assert_str(_world.boxes.at(0, 0).species).is_equal("flamon")


func test_boxes_that_grow_always_have_room() -> void:
	_world.leave_room(0)
	_world.boxes.config().grows = true
	_world.give([World.gift("one", {"creatures": [{"id": "aquamon"}]})])
	assert_int(_gifts.receive(&"one").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)


func test_a_locked_bag_receives_a_gift() -> void:
	_world.story.set_flag(&"bag_locked")
	_world.give([World.gift("one")])
	assert_int(_gifts.receive(&"one").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	_world.story.clear_flag(&"bag_locked")
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_an_item_refused_as_it_is_given_takes_the_others_back() -> void:
	_check_item_refused(false)


func test_an_item_refused_takes_the_others_back_from_a_locked_bag() -> void:
	_check_item_refused(true)


## Hearing of the Potion, a handler fills the bag with Antidotes.
func _check_item_refused(is_locked: bool) -> void:
	_world.items.bag_config().max_count = 5
	if is_locked:
		_world.story.set_flag(&"bag_locked")
	var parts := {
		"items": [{"id": "potion", "count": 2}, {"id": "antidote"}],
		"creatures": [{"id": "aquamon"}]
	}
	_world.give([World.gift("one", parts)])
	var bag := _world.bag
	bag.changed.connect(
		func(id: StringName, _count: int) -> void:
			if id == &"potion" and bag.room(&"antidote") > 0:
				bag.add(&"antidote", bag.room(&"antidote"))
	)
	assert_int(_gifts.receive(&"one").status).is_equal(WgMysteryGiftResult.Status.FAILED)
	_world.story.clear_flag(&"bag_locked")
	assert_array([bag.count(&"potion"), bag.count(&"antidote"), _held()]).is_equal([0, 5, 0])
	assert_bool(_gifts.has_received(&"one")).is_false()
	assert_str(_world.logged[-1]).starts_with("ERROR gift 'one'")
	# Still there once it fits.
	bag.remove(&"antidote", 5)
	bag.changed.disconnect(bag.changed.get_connections()[-1]["callable"])
	assert_int(_gifts.receive(&"one").status).is_equal(WgMysteryGiftResult.Status.RECEIVED)


## Hearing of the first Pokémon received, a handler takes the last places.
func test_a_pokemon_refused_as_it_is_given_takes_everything_back() -> void:
	_world.leave_room(3)
	var party := _world.party
	var boxes := _world.boxes
	party.remove(0)
	boxes.current = 1
	var before := [party.all(), boxes.filled(0), boxes.filled(1)]
	_world.give(
		[
			World.gift(
				"three",
				{
					"items": [{"id": "potion"}],
					"creatures": [{"id": "aquamon"}, {"id": "flamon"}, {"id": "leafmon"}]
				}
			)
		]
	)
	var fillers: Array[WgPokemon] = []
	boxes.changed.connect(
		func() -> void:
			if fillers.is_empty():
				while boxes.room() > 0:
					fillers.append(_world.make(&"plainmon"))
					boxes.store(fillers[-1])
	)
	assert_int(_gifts.receive(&"three").status).is_equal(WgMysteryGiftResult.Status.FAILED)
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_array(party.all()).is_equal(before[0])
	assert_int(boxes.filled(0) + boxes.filled(1)).is_equal(before[1] + before[2] + fillers.size())
	for box in 2:
		for slot in 2:
			var kept := boxes.at(box, slot)
			assert_bool(kept == null or kept.species == &"plainmon").is_true()
	assert_int(boxes.current).is_equal(1)
	assert_bool(_gifts.has_received(&"three")).is_false()


func test_a_code_opens_its_gift_whatever_its_capitals_and_the_space_around() -> void:
	_world.give([World.gift("free"), _coded("spring", "Spring-26")])
	assert_int((await _gifts.receive_code("spring-27")).status).is_equal(
		WgMysteryGiftResult.Status.UNKNOWN
	)
	assert_int((await _gifts.receive_code("")).status).is_equal(WgMysteryGiftResult.Status.UNKNOWN)
	assert_int((await _gifts.receive_code("   ")).status).is_equal(
		WgMysteryGiftResult.Status.UNKNOWN
	)
	assert_array(_gifts.received()).is_empty()
	var result := await _gifts.receive_code(" sPRING-26 ")
	assert_int(result.status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	assert_str(result.gift["id"]).is_equal("spring")


func test_a_code_s_fingerprint_is_its_gift_s_alone_and_does_not_show_it() -> void:
	var one := _gifts.fingerprint(&"one", "spring")
	assert_str(one).is_equal("one:SPRING".sha256_text())
	assert_str(one).is_equal(_gifts.fingerprint(&"one", " SPRING"))
	assert_str(one).is_not_equal(_gifts.fingerprint(&"two", "spring"))
	# Copied to another gift, it opens nothing.
	_world.give([World.gift("two", {"code": one})])
	assert_int((await _gifts.receive_code("spring")).status).is_equal(
		WgMysteryGiftResult.Status.UNKNOWN
	)


func test_a_code_has_1_to_15_plain_letters() -> void:
	for right: String in ["a", "ABCDEFGHIJKLMNO", " spring 2026 "]:
		assert_str(World.Codes.problem(right)).is_empty()
	for wrong: String in ["", "  ", "ABCDEFGHIJKLMNOP", "été"]:
		assert_str(World.Codes.problem(wrong)).is_not_empty()


func test_a_condition_reads_a_gift_received() -> void:
	_world.give([World.gift("spring-1.b")])
	assert_bool(_world.story.check("mystery_gift:spring-1.b")).is_false()
	_gifts.receive(&"spring-1.b")
	assert_bool(_world.story.check("mystery_gift:spring-1.b")).is_true()
	assert_bool(_world.story.check("!mystery_gift:spring-1.b")).is_false()
	assert_bool(_world.story.check("mystery_gift:other")).is_false()


func test_the_game_s_own_gift_is_found_without_asking_the_source() -> void:
	_gifts.source = _source
	_world.give([_coded("spring", "SPRING")])
	assert_int((await _gifts.receive_code("spring")).status).is_equal(
		WgMysteryGiftResult.Status.RECEIVED
	)
	assert_array(_source.asked).is_empty()


func test_a_code_the_game_does_not_know_is_asked_to_the_source() -> void:
	_gifts.source = _source
	_source.by_code = {
		"SUMMER": World.gift("summer"),
		"WRONG": World.gift("wrong", {"items": [{"id": "nothing"}]}),
		"OURS": World.gift("ours"),
	}
	_world.give([World.gift("ours")])
	assert_int((await _gifts.receive_code("summer")).status).is_equal(
		WgMysteryGiftResult.Status.RECEIVED
	)
	assert_int((await _gifts.receive_code("summer")).status).is_equal(
		WgMysteryGiftResult.Status.ALREADY
	)
	assert_int((await _gifts.receive_code("winter")).status).is_equal(
		WgMysteryGiftResult.Status.UNKNOWN
	)
	assert_int((await _gifts.receive_code("wrong")).status).is_equal(
		WgMysteryGiftResult.Status.FAILED
	)
	# The game's gift of that id wins: it has no code.
	assert_int((await _gifts.receive_code("ours")).status).is_equal(
		WgMysteryGiftResult.Status.UNKNOWN
	)
	assert_array(_source.asked).is_equal(["SUMMER", "SUMMER", "WINTER", "WRONG", "OURS"])
	_source.gifts = null
	assert_int((await _gifts.receive_code("summer")).status).is_equal(
		WgMysteryGiftResult.Status.NO_ANSWER
	)
	assert_int(_world.bag.count(&"potion")).is_equal(1)


func test_the_source_s_list_leaves_out_what_cannot_be_taken_from_it() -> void:
	assert_object(await _gifts.online_gifts()).is_null()
	_gifts.source = _source
	_world.give([World.gift("ours")])
	_source.gifts = [
		World.gift("ours"),
		_coded("secret", "SPRING"),
		World.gift("wrong", {"items": []}),
		World.gift("one"),
		World.gift("two"),
	]
	var listed: Array = await _gifts.online_gifts()
	assert_array(_ids(listed)).is_equal([&"one", &"two"])
	assert_int(_gifts.take(listed[0]).status).is_equal(WgMysteryGiftResult.Status.RECEIVED)
	assert_array(_ids(await _gifts.online_gifts())).is_equal([&"two"])
	_source.gifts = null
	assert_object(await _gifts.online_gifts()).is_null()
	_source.gifts = {"gifts": []}
	assert_object(await _gifts.online_gifts()).is_null()


func _ids(listed: Array) -> Array:
	return listed.map(func(gift: WgMysteryGift) -> StringName: return gift.id)


## Asks for `code`, not waiting; its status is added to `found` once known.
func _ask(code: String, found: Array[int]) -> void:
	found.append((await _gifts.receive_code(code)).status)


func test_a_question_given_up_is_answered_at_once_and_its_late_answer_ignored() -> void:
	_gifts.source = _source
	_source.is_slow = true
	_source.by_code = {"SUMMER": World.gift("summer")}
	var found: Array[int] = []
	_ask("summer", found)
	assert_array(found).is_empty()
	_gifts.cancel()
	assert_array(found).is_equal([WgMysteryGiftResult.Status.CANCELLED])
	_source.answer()
	assert_array(found).is_equal([WgMysteryGiftResult.Status.CANCELLED])
	assert_array(_gifts.received()).is_empty()
	assert_array(_source.asked).is_equal(["SUMMER", "cancel"])
	# Asked again, it is answered.
	_ask("summer", found)
	_source.answer()
	assert_array(found).is_equal(
		[WgMysteryGiftResult.Status.CANCELLED, WgMysteryGiftResult.Status.RECEIVED]
	)


func test_a_question_gives_up_the_one_before() -> void:
	_gifts.source = _source
	_source.is_slow = true
	_source.by_code = {"SUMMER": World.gift("summer"), "WINTER": World.gift("winter")}
	var found: Array[int] = []
	_ask("summer", found)
	_ask("winter", found)
	assert_array(found).is_equal([WgMysteryGiftResult.Status.CANCELLED])
	_source.answer()
	assert_array(found).is_equal(
		[WgMysteryGiftResult.Status.CANCELLED, WgMysteryGiftResult.Status.RECEIVED]
	)
	assert_bool(_gifts.has_received(&"summer")).is_false()


func test_a_new_game_never_gets_the_gift_asked_for_before() -> void:
	await _check_other_game(false)


func test_a_game_loaded_never_gets_the_gift_asked_for_before() -> void:
	await _check_other_game(true)


func _check_other_game(is_loaded: bool) -> void:
	_world.save.write(1)
	_gifts.source = _source
	_source.is_slow = true
	_source.by_code = {"SUMMER": World.gift("summer")}
	var found: Array[int] = []
	_ask("summer", found)
	if is_loaded:
		await _world.save.load_game(1)
	else:
		_world.save.new_game(2)
	_source.answer()
	assert_array(found).is_equal([WgMysteryGiftResult.Status.CANCELLED])
	assert_array(_gifts.received()).is_empty()
