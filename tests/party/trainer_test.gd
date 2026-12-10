extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Trainer := preload("res://addons/wildgrass/party/trainer.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_a_new_trainer_is_a_boy_with_the_default_names_and_an_id_drawn() -> void:
	_world.trainer.random.seed = 7
	_world.trainer.reset()
	var expected := RandomNumberGenerator.new()
	expected.seed = 7
	assert_bool(_world.trainer.girl).is_false()
	assert_str(_world.trainer.name).is_equal("Alex")
	assert_str(_world.trainer.girl_name).is_equal("Sam")
	assert_int(_world.trainer.id).is_equal(expected.randi_range(0, 0x3FFFFFFE))
	assert_int(_world.trainer.id).is_less(0x3FFFFFFF)


func test_the_girl_has_her_own_name_and_id() -> void:
	_world.trainer.reset()
	_world.trainer.boy_id = 123456789
	_world.trainer.girl = true
	assert_str(_world.trainer.name).is_equal("Sam")
	assert_int(_world.trainer.id).is_equal(123456789 ^ 0x28F4AB4C)
	_world.trainer.name = "Lea"
	assert_str(_world.trainer.girl_name).is_equal("Lea")
	assert_str(_world.trainer.boy_name).is_equal("Alex")


func test_the_id_shown_keeps_five_digits() -> void:
	_world.trainer.boy_id = 123456789
	assert_int(_world.trainer.shown_id()).is_equal(56789)


func test_kept_by_the_save_through_json() -> void:
	_world.trainer.reset()
	_world.trainer.boy_id = 987654321
	_world.trainer.name = "Remi"
	_world.trainer.girl = true
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_world.trainer.state()))
	_world.trainer.reset()
	_world.trainer.restore(saved)
	assert_bool(_world.trainer.girl).is_true()
	assert_int(_world.trainer.boy_id).is_equal(987654321)
	assert_str(_world.trainer.boy_name).is_equal("Remi")
	assert_str(_world.trainer.name).is_equal("Sam")


func test_player_in_a_text_says_the_name() -> void:
	_world.trainer.reset()
	assert_str(_world.texts.format("Hello {player}!")).is_equal("Hello Alex!")


func test_badges_are_given_taken_and_counted_once_each() -> void:
	var changes := [0]
	_world.trainer.badges_changed.connect(func() -> void: changes[0] += 1)
	assert_bool(_world.trainer.give_badge(&"badge_3")).is_true()
	assert_bool(_world.trainer.give_badge(&"badge_3")).is_true()
	assert_bool(_world.trainer.give_badge(&"badge_8")).is_true()
	assert_bool(_world.trainer.has_badge(&"badge_3")).is_true()
	assert_bool(_world.trainer.has_badge(&"badge_1")).is_false()
	assert_int(_world.trainer.badge_count()).is_equal(2)
	assert_int(changes[0]).is_equal(2)
	assert_bool(_world.trainer.take_badge(&"badge_3")).is_true()
	assert_bool(_world.trainer.take_badge(&"badge_3")).is_true()
	assert_bool(_world.trainer.has_badge(&"badge_3")).is_false()
	assert_int(_world.trainer.badge_count()).is_equal(1)
	assert_int(changes[0]).is_equal(3)
	_world.trainer.reset()
	assert_int(_world.trainer.badge_count()).is_equal(0)
	_world.trainer.restore({})
	# A new game and a game loaded are told too.
	assert_int(changes[0]).is_equal(5)


func test_a_badge_the_config_does_not_list_is_refused_and_logged_once() -> void:
	_world.trainer.config().badges.assign(["boulder", "cascade"])
	assert_bool(_world.trainer.give_badge(&"badge_1")).is_false()
	assert_bool(_world.trainer.give_badge(&"badge_1")).is_false()
	assert_bool(_world.trainer.take_badge(&"thunder")).is_false()
	assert_bool(_world.trainer.give_badge(&"cascade")).is_true()
	assert_int(_world.trainer.badge_count()).is_equal(1)
	assert_array(_world.logged).is_equal(
		[
			"WARN no badge 'badge_1' in the trainer config's badges",
			"WARN no badge 'thunder' in the trainer config's badges"
		]
	)


func test_the_config_lists_eight_badges_and_drops_empty_and_repeated_ids() -> void:
	var made := WgTrainerConfig.new()
	assert_array(made.badges).is_equal(
		["badge_1", "badge_2", "badge_3", "badge_4", "badge_5", "badge_6", "badge_7", "badge_8"]
	)
	var problems := made.load_data({"badges": ["a", "", "b", "a"]}, "trainer")
	assert_array(made.badges).is_equal(["a", "b"])
	assert_array(problems).is_equal(
		["trainer: badges: an empty id; left out", "trainer: badges: 'a' twice; kept once"]
	)


func test_badges_are_saved_in_the_config_s_order_and_an_old_save_has_none() -> void:
	_world.trainer.give_badge(&"badge_5")
	_world.trainer.give_badge(&"badge_2")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_world.trainer.state()))
	assert_array(saved["badges"]).is_equal(["badge_2", "badge_5"])
	_world.trainer.reset()
	_world.trainer.restore(saved)
	assert_bool(_world.trainer.has_badge(&"badge_2")).is_true()
	assert_bool(_world.trainer.has_badge(&"badge_5")).is_true()
	assert_int(_world.trainer.badge_count()).is_equal(2)
	# A badge no longer listed is left out; an old save has none.
	saved["badges"] = ["badge_2", "gone"]
	_world.trainer.restore(saved)
	assert_int(_world.trainer.badge_count()).is_equal(1)
	saved.erase("badges")
	_world.trainer.restore(saved)
	assert_int(_world.trainer.badge_count()).is_equal(0)


func test_conditions_read_a_badge_won_and_at_least_a_count() -> void:
	_world.trainer.give_badge(&"badge_2")
	_world.trainer.give_badge(&"badge_6")
	var story := _world.story
	assert_bool(story.check("badge:badge_2")).is_true()
	assert_bool(story.check("badge:badge_1")).is_false()
	assert_bool(story.check("!badge:badge_1")).is_true()
	assert_bool(story.check("badges:0")).is_true()
	assert_bool(story.check("badges:2")).is_true()
	assert_bool(story.check("badges:3")).is_false()
	# A wrong number is read by nobody: false.
	assert_bool(story.check("badges:two")).is_false()
	# A game's own story value `badges` is not the count.
	assert_bool(story.check("badges >= 1")).is_false()


func test_a_new_trainer_is_started_now_and_the_save_keeps_it() -> void:
	_world.trainer.now = func() -> int: return 1773576000
	_world.trainer.reset()
	assert_int(_world.trainer.started).is_equal(1773576000)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_world.trainer.state()))
	_world.trainer.now = func() -> int: return 5
	_world.trainer.reset()
	assert_int(_world.trainer.started).is_equal(5)
	_world.trainer.restore(saved)
	assert_int(_world.trainer.started).is_equal(1773576000)


func test_the_start_date_is_the_day_in_the_computer_s_time_zone() -> void:
	# 15 March 2026, half past midnight UTC.
	_world.trainer.started = 1773532800 + 30 * 60
	_world.trainer.time_zone = func() -> int: return 60
	assert_dict(_world.trainer.started_date()).is_equal({"day": 15, "month": 3, "year": 2026})
	_world.trainer.time_zone = func() -> int: return -60
	assert_dict(_world.trainer.started_date()).is_equal({"day": 14, "month": 3, "year": 2026})


func test_a_game_saved_before_the_start_was_kept_has_no_start_date() -> void:
	_world.trainer.reset()
	var saved := _world.trainer.state()
	saved.erase("started")
	_world.trainer.restore(saved)
	assert_int(_world.trainer.started).is_equal(0)
	assert_dict(_world.trainer.started_date()).is_empty()
