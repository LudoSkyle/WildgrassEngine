extends GdUnitTestSuite

# The game saved as a mystery gift is received, what it keeps of them, and a
# whole trial: a code, the gift, the game loaded, the code again.

const World := preload("res://tests/support/gift_world.gd")

var _world: World
var _gifts: WgMysteryGiftsService


func before_test() -> void:
	_world = World.new(self)
	_gifts = _world.mystery_gifts
	(
		_world
		. give(
			[
				(
					World
					. gift(
						"spring",
						{
							"code": World.Codes.fingerprint("spring", "SPRING"),
							"items": [{"id": "potion", "count": 2}],
							"creatures": [{"id": "aquamon", "given_name": "Bubbles"}],
							"eggs": [{"id": "leafmon"}],
						}
					)
				)
			]
		)
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The game file of `slot`.
func _game(slot: int) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(slot)))


func _parts(slot: int) -> Dictionary:
	return _game(slot)["parts"]


func test_a_code_s_gift_is_saved_and_the_game_loaded_refuses_it_again() -> void:
	_world.save.new_game(1)
	var result := await _gifts.receive_code("spring")
	assert_array([result.status, result.is_saved]).is_equal(
		[WgMysteryGiftResult.Status.RECEIVED, true]
	)
	var before := _gifts.received()
	# What is done after, not saved, is lost; the gift is not.
	_world.bag.remove(&"potion", 2)
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(2)
	(
		assert_array(
			_world.party.all().map(func(each: WgPokemon) -> StringName: return each.species)
		)
		. is_equal([&"aquamon", &"leafmon"])
	)
	assert_str(_world.party.at(0).nickname).is_equal("Bubbles")
	assert_bool(_world.party.at(1).is_egg()).is_true()
	assert_array(_gifts.received()).is_equal(before)
	assert_int((await _gifts.receive_code("spring")).status).is_equal(
		WgMysteryGiftResult.Status.ALREADY
	)
	assert_int(_world.party.size()).is_equal(2)
	# Another game may receive it.
	_world.save.new_game(2)
	assert_int((await _gifts.receive_code("spring")).status).is_equal(
		WgMysteryGiftResult.Status.RECEIVED
	)


func test_a_game_that_received_nothing_has_no_part() -> void:
	_world.save.write(1)
	assert_dict(_parts(1)).not_contains_keys(["mystery_gifts"])
	_gifts.receive(&"spring")
	assert_dict(_parts(1)).contains_keys(["mystery_gifts"])
	_world.save.new_game(2)
	_world.save.write(2)
	assert_dict(_parts(2)).not_contains_keys(["mystery_gifts"])
	# Loaded over a game that received it.
	await _world.save.load_game(1)
	await _world.save.load_game(2)
	assert_array(_gifts.received()).is_empty()


func test_what_a_handler_changes_as_the_gift_comes_is_saved_with_it() -> void:
	_world.save.new_game(1)
	var story := _world.story
	var heard: Array[String] = []
	_gifts.gift_received.connect(
		func(gift: Dictionary) -> void:
			heard.append(gift["id"])
			story.set_flag(&"thanked")
	)
	_gifts.receive(&"spring")
	assert_array(heard).is_equal(["spring"])
	story.clear_flag(&"thanked")
	await _world.save.load_game(1)
	assert_bool(story.has(&"thanked")).is_true()


func test_saving_forbidden_the_gift_is_given_and_said_not_saved() -> void:
	_world.save.new_game(1)
	_world.story.set_flag(&"save_disabled")
	var result := _gifts.receive(&"spring")
	assert_array([result.status, result.is_saved]).is_equal(
		[WgMysteryGiftResult.Status.RECEIVED, false]
	)
	assert_int(_world.bag.count(&"potion")).is_equal(2)
	assert_bool(_world.save.has(1)).is_false()


func test_a_gift_is_saved_without_the_save_s_sound() -> void:
	var said: Array[String] = []
	_world.save.written.connect(func(slot: int) -> void: said.append("written %d" % slot))
	_world.save.written_quietly.connect(func(slot: int) -> void: said.append("quiet %d" % slot))
	_world.save.new_game(1)
	assert_bool(_gifts.receive(&"spring").is_saved).is_true()
	assert_array(said).is_equal(["quiet 1"])
	# The player's own save keeps its sound.
	_world.save.write(1)
	assert_array(said).is_equal(["quiet 1", "written 1"])


func test_two_gifts_in_a_new_game_never_saved_are_both_saved() -> void:
	_world.give([World.gift("one"), World.gift("two")])
	_world.save.new_game(1)
	assert_bool(_world.services.autosave.may_write()).is_false()
	assert_bool(_gifts.receive(&"one").is_saved).is_true()
	# The slot is this game's: the autosave may write it too.
	assert_bool(_world.services.autosave.may_write()).is_true()
	assert_bool(_gifts.receive(&"two").is_saved).is_true()
	assert_array((_parts(1)["mystery_gifts"] as Dictionary)["received"]).has_size(2)


func test_a_gift_writes_the_file_and_the_card_a_save_does() -> void:
	_world.save.new_game(1)
	_world.save.write(1)
	# Read once, kept: the gift's write must drop it.
	_world.save.summary(1)
	_gifts.receive(&"spring")
	var game := _game(1)
	var card := _world.save.summary(1)
	assert_int(_world.save.writes).is_equal(2)
	_world.save.write(1)
	var saved := _game(1)
	assert_dict(card).is_equal(_world.save.summary(1))
	assert_array(card["party"]).has_size(2)
	assert_int(int(saved["writes"])).is_equal(3)
	for of_a_moment: String in ["saved_at", "writes"]:
		game.erase(of_a_moment)
		saved.erase(of_a_moment)
	assert_dict(game).is_equal(saved)


func test_another_game_s_file_is_never_written_over() -> void:
	_world.bag.add(&"antidote", 7)
	_world.save.write(1)
	# A new game in the same slot, not saved by the player yet.
	_world.save.new_game(1)
	var result := _gifts.receive(&"spring")
	assert_array([result.status, result.is_saved]).is_equal(
		[WgMysteryGiftResult.Status.RECEIVED, false]
	)
	assert_dict(_parts(1)).not_contains_keys(["mystery_gifts"])
	# The player saves over it: it is this game's file from then on.
	_world.save.write(1)
	_world.give([World.gift("other")])
	assert_bool(_gifts.receive(&"other").is_saved).is_true()


func test_a_battle_open_the_gift_is_given_and_said_not_saved() -> void:
	_world.save.new_game(1)
	_world.save.refused_now = func() -> bool: return true
	var result := _gifts.receive(&"spring")
	assert_array([result.status, result.is_saved]).is_equal(
		[WgMysteryGiftResult.Status.RECEIVED, false]
	)


func test_a_file_that_cannot_be_written_the_gift_is_given_and_kept_by_the_next_save() -> void:
	_world.save.new_game(1)
	# A part no file can hold: the write fails.
	var broken := {"node": _world.root}
	_world.save.add_part(
		&"broken", func() -> Dictionary: return broken, _nothing.unbind(1), _nothing
	)
	var result := _gifts.receive(&"spring")
	assert_array([result.status, result.is_saved]).is_equal(
		[WgMysteryGiftResult.Status.RECEIVED, false]
	)
	assert_bool(_world.save.has(1)).is_false()
	broken.clear()
	assert_bool(_world.save.write()).is_true()
	assert_dict(_parts(1)).contains_keys(["mystery_gifts"])


func _nothing() -> void:
	pass


func test_every_slot_taken_the_gift_is_given_and_said_not_saved() -> void:
	(_world.config.get_config(&"save") as WgSaveConfig).slots = 1
	_world.save.write(1)
	_world.save.new_game()
	assert_int(_world.save.slot).is_equal(0)
	var result := _gifts.receive(&"spring")
	assert_array([result.status, result.is_saved]).is_equal(
		[WgMysteryGiftResult.Status.RECEIVED, false]
	)
	assert_dict(_parts(1)).not_contains_keys(["mystery_gifts"])


func test_a_refused_gift_writes_nothing() -> void:
	_world.save.new_game(1)
	_world.leave_room(0)
	assert_int(_gifts.receive(&"spring").status).is_equal(
		WgMysteryGiftResult.Status.NO_POKEMON_ROOM
	)
	assert_bool(_world.save.has(1)).is_false()


func test_a_broken_part_keeps_what_can_be_read() -> void:
	_gifts.restore({"received": 4})
	assert_array(_gifts.received()).is_empty()
	(
		_gifts
		. restore(
			(
				World
				. through_json(
					{
						"received":
						[
							3,
							{"title": "No id"},
							{"id": 5},
							{
								"id": "one",
								"title": 7,
								"pokemon": "x",
								"items": [["potion"], ["potion", 2]]
							},
							{"id": "one", "title": "Twice"},
							{
								"id": "two",
								"title": "Two",
								"pokemon": [4, {"species": "gone", "form": "x"}]
							},
						]
					}
				)
			)
		)
	)
	(
		assert_array(_gifts.received())
		. is_equal(
			[
				{"id": "one", "title": "", "pokemon": [], "items": [["potion", 2]]},
				{
					"id": "two",
					"title": "Two",
					"pokemon":
					[{"species": "gone", "form": 0, "shiny": false, "female": false, "egg": false}],
					"items": []
				},
			]
		)
	)


func test_protagonists_share_the_gifts_received() -> void:
	_gifts.receive(&"spring")
	_world.services.protagonists.switch_to("May")
	assert_bool(_gifts.has_received(&"spring")).is_true()
