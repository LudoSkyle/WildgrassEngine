extends GdUnitTestSuite

# A mystery gift read, from the game's files or from outside: every part is
# checked; one wrong and the whole gift is left out, logged, the others kept.

const World := preload("res://tests/support/gift_world.gd")
## Each a part no Pokémon of a gift may have.
const WRONG_POKEMON: Array[Dictionary] = [
	{"id": "nobody"},
	{"id": 7},
	{"id": "../aquamon"},
	{"level": 0},
	{"level": 101},
	{"level": 5.5},
	{"level": "5"},
	{"level": 1e300},
	{"shiny": 1},
	{"no_shiny": "yes"},
	{"form": 1},
	{"gender": 3},
	{"nature": "sunny"},
	{"nature": 2},
	{"given_name": ""},
	{"given_name": "ABCDEFGHIJKLMNOPQRSTU"},
	{"given_name": 12},
	{"captured_with": "no_ball"},
	{"item": "nothing"},
	{"ability": "nothing"},
	{"loyalty": 256},
	{"stats": [32, 0, 0, 0, 0, 0]},
	{"stats": [1, 2, 3]},
	{"stats": 31},
	{"bonus": [253, 0, 0, 0, 0, 0]},
	{"bonus": [252, 252, 7, 0, 0, 0]},
	{"moves": ["nothing"]},
	{"moves": ["ember", "ember", "ember", "ember", "ember"]},
	{"moves": "ember"},
	{"trainer_name": []},
	{"trainer_id": -1},
]
## Each a part no gift may have.
const WRONG_GIFTS: Array[Dictionary] = [
	{"giftId": ""},
	{"giftId": "a b"},
	{"giftId": "a[give=potion]"},
	{"giftId": null},
	{"giftId": 1.5},
	{"title": null},
	{"title": "   "},
	{"title": {}},
	{"title": {"en": 4}},
	{"items": []},
	{"items": "potion"},
	{"items": ["potion"]},
	{"items": [{"id": "nothing"}]},
	{"items": [{"id": "potion", "count": 0}]},
	{"items": [{"id": "potion", "count": 1000}]},
	{"items": [{"id": "potion", "count": 1.5}]},
	{"creatures": {"id": "aquamon"}},
	{"eggs": [3]},
	{"code": "SPRING"},
	{"code": 12},
]

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The only gift read of one made of `parts`; null if it was left out.
func _read(parts: Dictionary, id: Variant = "gift") -> WgMysteryGift:
	_world.logged.clear()
	_world.give(World.through_json([World.gift(id, parts)]))
	var read := _world.mystery_gifts.gifts()
	return read[0] if not read.is_empty() else null


func _read_pokemon(parts: Dictionary, list := "creatures") -> WgMysteryGift:
	return _read({list: [{"id": "aquamon"}.merged(parts, true)]})


func test_a_game_has_no_gift_by_default() -> void:
	assert_array(WgMysteryGiftsConfig.new().gifts).is_empty()
	assert_array(_world.mystery_gifts.gifts()).is_empty()
	assert_array(_world.warnings()).is_empty()


func test_the_gifts_are_read_from_the_config_s_file() -> void:
	_world.sandbox.write_json("config/mystery_gifts.json", {"gifts": [World.gift("spring")]})
	assert_str(_world.mystery_gifts.gift(&"spring").title_text()).is_equal("A gift")


func test_a_gift_holds_its_items_its_pokemon_then_its_eggs() -> void:
	var gift := _read(
		{
			"items":
			[{"id": "potion", "count": 3}, {"id": "antidote", "count": null}, {"id": "potion"}],
			"eggs": [{"id": "leafmon"}],
			"creatures": [{"id": "aquamon"}, {"id": "flamon", "level": 30}],
		}
	)
	assert_dict(gift.items).is_equal({&"potion": 4, &"antidote": 1})
	var read := []
	for each in gift.pokemon:
		read.append([each["species"], each["level"], each["egg"]])
	assert_array(read).is_equal(
		[[&"aquamon", 5, false], [&"flamon", 30, false], [&"leafmon", 1, true]]
	)
	assert_array(_world.warnings()).is_empty()


func test_a_pokemon_s_keys_become_the_options_it_is_made_with() -> void:
	var gift := _read_pokemon(
		{
			"shiny": true,
			"form": 0,
			"gender": 1,
			"nature": "modest",
			"given_name": "Bubbles",
			"captured_with": "master_ball",
			"item": "potion",
			"ability": "torrent",
			"loyalty": 200,
			"stats": [31, null, 0, 1, 2, 3],
			"bonus": [252, 0, 0, 252, 0, 6],
			"moves": ["ember", null, "__undef__", "__remove__"],
			"trainer_name": "Oak",
			"trainer_id": 7,
			"level": null,
		}
	)
	(
		assert_dict(gift.pokemon[0]["options"])
		. is_equal(
			{
				"shiny": true,
				"form": 0,
				"gender": 1,
				"nature": &"modest",
				"nickname": "Bubbles",
				"ball": &"master_ball",
				"held_item": &"potion",
				"ability": &"torrent",
				"friendship": 200,
				"ivs":
				{
					&"hp": 31,
					&"defense": 0,
					&"speed": 1,
					&"special_attack": 2,
					&"special_defense": 3
				},
				"evs":
				{
					&"hp": 252,
					&"attack": 0,
					&"defense": 0,
					&"speed": 252,
					&"special_attack": 0,
					&"special_defense": 6
				},
				"moves": [&"ember", null, null, &""],
				"trainer_name": "Oak",
				"trainer_id": 7,
			}
		)
	)
	assert_int(gift.pokemon[0]["level"]).is_equal(5)
	assert_array(_world.warnings()).is_empty()
	assert_dict(_read_pokemon({"no_shiny": true, "shiny": true}).pokemon[0]["options"]).is_equal(
		{"shiny": false}
	)
	assert_dict(_read_pokemon({"nature": 1}).pokemon[0]["options"]).is_equal({"nature": 1})


func test_a_pokemon_with_a_wrong_part_leaves_its_whole_gift_out() -> void:
	for parts in WRONG_POKEMON:
		for list: String in ["creatures", "eggs"]:
			assert_object(_read_pokemon(parts, list)).override_failure_message(str(parts)).is_null()
			assert_array(_world.warnings()).has_size(1)


func test_a_gift_with_a_wrong_part_is_left_out() -> void:
	for parts in WRONG_GIFTS:
		_world.logged.clear()
		_world.give(World.through_json([World.gift("wrong", parts), World.gift("right")]))
		assert_array(_ids()).override_failure_message(str(parts)).is_equal([&"right"])
		assert_array(_world.warnings()).has_size(1)


func _ids() -> Array:
	return _world.mystery_gifts.gifts().map(func(gift: WgMysteryGift) -> StringName: return gift.id)


func test_what_is_not_an_object_is_left_out() -> void:
	_world.give(["gift", null, 4, [], World.gift("right")])
	assert_array(_ids()).is_equal([&"right"])
	assert_array(_world.warnings()).has_size(4)


func test_a_code_in_clear_is_refused_and_not_logged() -> void:
	assert_object(_read({"code": "SPRING"})).is_null()
	assert_str(str(_world.warnings())).contains("make_code.gd").not_contains("SPRING")


func test_a_text_that_could_act_as_it_is_shown_is_refused() -> void:
	for text: String in ["[give=potion*5]", "{value:secret}", "\\v1", "a]", "}"]:
		assert_object(_read({"title": text})).is_null()
		assert_object(_read({"title": {"en": "A gift", "fr": text}})).is_null()
		for key: String in ["given_name", "trainer_name"]:
			assert_object(_read_pokemon({key: text})).is_null()


func test_an_id_that_is_a_path_reaches_no_other_folder() -> void:
	var gem := WgItem.new()
	gem.id = &"gem"
	var folder := _world.sandbox.root + "secret/"
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "items/")
	ResourceSaver.save(gem, folder + "gem.tres")
	assert_bool(_world.items.has(&"../secret/gem")).is_true()
	assert_object(_read({"items": [{"id": "../secret/gem"}]})).is_null()


func test_a_key_not_known_is_logged_and_ignored() -> void:
	assert_object(_read({"expires": "2027"})).is_not_null()
	assert_str(str(_world.warnings())).contains("expires")
	assert_dict(_read_pokemon({"colour": "red"}).pokemon[0]["options"]).is_empty()
	assert_str(str(_world.warnings())).contains("colour")


func test_an_id_may_be_a_whole_number_and_64_letters_at_most() -> void:
	assert_str(_read({}, 42).id).is_equal("42")
	assert_object(_read({}, "a".repeat(64))).is_not_null()
	assert_object(_read({}, "a".repeat(65))).is_null()


func test_a_gift_holds_30_things_at_most() -> void:
	var potions := []
	for index in 29:
		potions.append({"id": "potion"})
	assert_object(_read({"items": potions, "eggs": [{"id": "aquamon"}]})).is_not_null()
	(
		assert_object(_read({"items": potions, "eggs": [{"id": "aquamon"}, {"id": "aquamon"}]}))
		. is_null()
	)


func test_200_gifts_of_a_list_are_read_at_most() -> void:
	var gifts := []
	for index in 201:
		gifts.append(World.gift(index))
	_world.give(gifts)
	assert_array(_ids()).has_size(200)
	assert_array(_world.warnings()).has_size(1)


func test_of_two_gifts_with_one_id_the_first_is_kept() -> void:
	_world.give([World.gift("twin", {"title": "First"}), World.gift("twin", {"title": "Second"})])
	assert_array(_ids()).is_equal([&"twin"])
	assert_str(_world.mystery_gifts.gift(&"twin").title_text()).is_equal("First")
	assert_str(str(_world.warnings())).contains("twin")


func test_a_title_shows_in_the_language_played_else_in_english_else_in_the_first() -> void:
	var titles := {"de": "Hallo", "en": "Hello", "fr": "Bonjour"}
	assert_str(WgMysteryGift.title_in(titles, "fr")).is_equal("Bonjour")
	assert_str(WgMysteryGift.title_in(titles, "fr_CA")).is_equal("Bonjour")
	assert_str(WgMysteryGift.title_in(titles, "es")).is_equal("Hello")
	assert_str(WgMysteryGift.title_in({"de": "Hallo", "fr": "Bonjour"}, "es")).is_equal("Hallo")
	assert_str(WgMysteryGift.title_in("Hello", "fr")).is_equal("Hello")
	assert_str(WgMysteryGift.title_in({}, "fr")).is_empty()
	assert_dict(_read({"title": titles}).title).is_equal(titles)


func test_control_characters_are_dropped_from_a_text() -> void:
	assert_str(_read({"title": "A\n\u0007 gift\t"}).title).is_equal("A gift")
	(
		assert_str(_read_pokemon({"given_name": "Bub\u0085bles"}).pokemon[0]["options"]["nickname"])
		. is_equal("Bubbles")
	)
