extends GdUnitTestSuite

signal restored_late

const World := preload("res://tests/support/walking_world.gd")
const Log := preload("res://addons/wildgrass/core/log/log.gd")

var _world: World
var _events: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_events = []
	var potion := WgItem.new()
	potion.id = &"potion"
	_world.items.register(potion)
	var save := _world.save
	save.written.connect(func(slot: int) -> void: _events.append("written %d" % slot))
	save.loaded.connect(func(slot: int) -> void: _events.append("loaded %d" % slot))
	save.new_game_started.connect(func(slot: int) -> void: _events.append("new game %d" % slot))
	save.erased.connect(func(slot: int) -> void: _events.append("erased %d" % slot))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _config(values: Dictionary) -> void:
	_world.sandbox.write_json("config/save.json", values)


func _file(slot: int) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(slot)))


func _play() -> void:
	_world.story.set_flag(&"bell_told")
	_world.story.set_value(&"player", "Ludo")
	_world.bag.add(&"potion", 3)
	_world.bag.add_money(500)
	_world.clock.advance(125.5)


func test_a_game_written_comes_back_whole() -> void:
	_play()
	assert_bool(_world.save.write(1)).is_true()
	assert_str(_world.save.path_of(1)).is_equal(_world.sandbox.root + "saves/saves/game-1.json")
	assert_int(_world.save.slot).is_equal(1)
	_world.save.new_game(2)
	assert_bool(_world.story.has(&"bell_told")).is_false()
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_float(_world.clock.seconds).is_equal(0.0)
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_bool(_world.story.has(&"bell_told")).is_true()
	assert_str(_world.story.value(&"player")).is_equal("Ludo")
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_int(_world.bag.money).is_equal(500)
	assert_float(_world.clock.seconds).is_equal(125.5)
	assert_int(_world.save.slot).is_equal(1)
	assert_array(_events).is_equal(["written 1", "new game 2", "loaded 1"])
	var file := _file(1)
	assert_int(int(file["format"])).is_equal(1)
	assert_array((file["parts"] as Dictionary).keys()).is_equal(
		[
			"story",
			"quests",
			"bag",
			"berries",
			"shops",
			"trainer",
			"pokemon",
			"party",
			"pokerus",
			"boxes",
			"daycare",
			"safari",
			"field_steps",
			"clock",
			"daytime",
			"temporary_forms",
			"weather",
			"pokedex",
			"encounters",
			"honey_trees",
			"zones",
			"nuzlocke",
			"hall_of_fame",
			"mining",
			"followers",
			"ride",
			"tiles",
			"map",
			"lights",
			"overlays",
			"screen",
			"look",
			"protagonists",
			"audio",
			"lists",
			"timer",
			"messages"
		]
	)
	assert_bool(FileAccess.file_exists(_world.save.path_of(1) + ".tmp")).is_false()


func test_with_no_maximum_slots_go_on_after_the_last_used() -> void:
	var save := _world.save
	assert_array(save.slots()).is_equal([1])
	save.write(1)
	save.write(3)
	assert_array(save.slots()).is_equal([1, 2, 3, 4])
	assert_int(save.first_empty()).is_equal(2)


func test_a_maximum_bounds_the_slots_and_a_single_game_has_one_file() -> void:
	_config({"slots": 2})
	var save := _world.save
	assert_array(save.slots()).is_equal([1, 2])
	save.write(1)
	save.write(2)
	assert_int(save.first_empty()).is_equal(0)
	assert_bool(save.write(3)).is_false()
	assert_bool(save.has(3)).is_false()
	_world.config.register(&"save", WgSaveConfig, "save")
	_config({"slots": 1, "file": "game"})
	assert_str(save.path_of(1)).is_equal(_world.sandbox.root + "saves/game.json")
	assert_array(save.slots()).is_equal([1])
	assert_array(_world.logged).is_equal(["ERROR no slot 3 to write in (slots 2)"])


func test_writing_takes_the_game_s_slot_else_the_first_empty_one() -> void:
	var save := _world.save
	save.write(1)
	save.new_game()
	assert_int(save.slot).is_equal(2)
	assert_bool(save.has(2)).is_false()
	save.write()
	assert_bool(save.has(2)).is_true()
	save.new_game(5)
	save.write()
	assert_bool(save.has(5)).is_true()


func test_a_new_game_resets_every_part_then_tells_the_game() -> void:
	var told: Array[int] = []
	_world.hooks.add(&"new_game", &"test", func(slot: int) -> void: told.append(slot))
	_play()
	_world.save.new_game(3)
	assert_bool(_world.story.has(&"bell_told")).is_false()
	assert_int(_world.bag.money).is_equal(0)
	assert_array(told).is_equal([3])
	assert_array(_events).is_equal(["new game 3"])


func test_a_part_no_one_added_is_kept_and_one_the_file_lacks_is_reset() -> void:
	_world.sandbox.write_json(
		"saves/saves/game-1.json",
		{"format": 1, "parts": {"story": {"flags": ["met"]}, "medals": {"won": [25]}}}
	)
	_world.bag.add(&"potion")
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_bool(_world.story.has(&"met")).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	_world.save.write()
	assert_that(_file(1)["parts"]["medals"]).is_equal({"won": [25.0]})
	_world.save.new_game(2)
	_world.save.write()
	assert_bool((_file(2)["parts"] as Dictionary).has("medals")).is_false()


func test_reset_empties_every_part_and_forgets_the_game_telling_no_one() -> void:
	_world.sandbox.write_json(
		"saves/saves/game-1.json", {"format": 1, "parts": {"medals": {"won": [25]}}}
	)
	assert_bool(await _world.save.load_game(1)).is_true()
	_play()
	_events.clear()
	_world.save.reset()
	assert_int(_world.save.slot).is_equal(0)
	assert_bool(_world.story.has(&"bell_told")).is_false()
	assert_int(_world.bag.money).is_equal(0)
	assert_array(_events).is_empty()
	_world.save.write(2)
	assert_bool((_file(2)["parts"] as Dictionary).has("medals")).is_false()


func test_parts_are_restored_in_order_a_coroutine_awaited_before_the_game_is_told() -> void:
	var order: Array[String] = []
	_world.save.add_part(
		&"late",
		func() -> Dictionary: return {"x": 1},
		func(_state: Dictionary) -> void:
			await restored_late
			order.append("late"),
		func() -> void: pass
	)
	# Added after it: restored after it, once it is done.
	_world.save.add_part(
		&"after",
		func() -> Dictionary: return {"x": 1},
		func(_state: Dictionary) -> void: order.append("after"),
		func() -> void: pass
	)
	_world.hooks.add(
		&"game_loaded", &"test", func(slot: int) -> void: order.append("loaded %d" % slot)
	)
	_world.save.write(1)
	var done := [false]
	var loading := func() -> void: done[0] = await _world.save.load_game(1)
	loading.call()
	assert_bool(done[0]).is_false()
	assert_array(order).is_empty()
	restored_late.emit()
	assert_bool(done[0]).is_true()
	assert_array(order).is_equal(["late", "after", "loaded 1"])
	assert_bool(_world.save.add_part(&"bag", Callable(), Callable(), Callable())).is_false()
	assert_array(_world.save.part_names()).is_equal(
		[
			&"story",
			&"quests",
			&"bag",
			&"berries",
			&"shops",
			&"trainer",
			&"pokemon",
			&"party",
			&"pokerus",
			&"boxes",
			&"pc",
			&"mystery_gifts",
			&"daycare",
			&"safari",
			&"field_steps",
			&"clock",
			&"daytime",
			&"temporary_forms",
			&"weather",
			&"pokedex",
			&"encounters",
			&"radar",
			&"honey_trees",
			&"zones",
			&"nuzlocke",
			&"hall_of_fame",
			&"mining",
			&"followers",
			&"ride",
			&"tiles",
			&"map",
			&"lights",
			&"overlays",
			&"screen",
			&"look",
			&"protagonists",
			&"audio",
			&"lists",
			&"timer",
			&"messages",
			&"late",
			&"after"
		]
	)
	assert_array(_world.logged).is_equal(["ERROR a part 'bag' is already added"])


func test_a_check_may_refuse_a_load_before_anything_is_restored() -> void:
	_world.save.add_part(
		&"guard",
		func() -> Dictionary: return {"ok": false},
		func(_state: Dictionary) -> void: pass,
		func() -> void: pass,
		func(state: Dictionary) -> bool: return state["ok"]
	)
	_world.story.set_flag(&"saved")
	_world.save.write(1)
	_world.save.new_game(2)
	_world.story.set_flag(&"now")
	assert_bool(await _world.save.load_game(1)).is_false()
	assert_bool(_world.story.has(&"now")).is_true()
	assert_bool(_world.story.has(&"saved")).is_false()
	assert_int(_world.save.slot).is_equal(2)


func test_an_older_game_is_upgraded_and_a_newer_or_broken_one_refused() -> void:
	_world.hooks.add(
		&"save_upgrade",
		&"test",
		func(parts: Dictionary, version: String) -> Dictionary:
			if version == "0.9":
				parts["story"]["flags"] = ["bell_told"]
			return parts
	)
	_world.sandbox.write_json(
		"saves/saves/game-1.json",
		{"format": 1, "game_version": "0.9", "parts": {"story": {"flags": ["bell"]}}}
	)
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_bool(_world.story.has(&"bell_told")).is_true()
	_world.sandbox.write_json(
		"saves/saves/game-2.json", {"format": 2, "parts": {"story": {"flags": ["later"]}}}
	)
	_world.sandbox.write("saves/saves/game-3.json", "{ not json")
	assert_bool(await _world.save.load_game(2)).is_false()
	assert_bool(await _world.save.load_game(3)).is_false()
	assert_bool(await _world.save.load_game(4)).is_false()
	assert_bool(_world.story.has(&"later")).is_false()
	assert_int(_world.save.slot).is_equal(1)
	assert_that(_world.save.summary(3)).is_equal({"damaged": true})
	# The broken file is left as it is.
	(
		assert_array([FileAccess.get_file_as_string(_world.save.path_of(3)), _world.save.has(3)])
		. is_equal(["{ not json", true])
	)
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"ERROR game-2.json: written by a newer engine (format 2, this one reads 1)",
				"ERROR game-3.json: not a saved game",
				"ERROR slot 4 holds no game",
			]
		)
	)


func test_the_file_keeps_the_game_s_version_given_to_the_upgrade() -> void:
	var before: Variant = ProjectSettings.get_setting("application/config/version", "")
	ProjectSettings.set_setting("application/config/version", "1.2.3")
	var given: Array[String] = []
	_world.hooks.add(
		&"save_upgrade",
		&"test",
		func(parts: Dictionary, version: String) -> Dictionary:
			given.append(version)
			return parts
	)
	_world.save.write(1)
	ProjectSettings.set_setting("application/config/version", before)
	assert_str(_file(1)["game_version"]).is_equal("1.2.3")
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_array(given).is_equal(["1.2.3"])


func test_a_summary_shows_the_play_time_and_what_the_game_adds() -> void:
	_world.hooks.add(
		&"save_summary",
		&"test",
		func(summary: Dictionary, slot: int) -> Dictionary:
			summary["name"] = "Ludo %d" % slot
			return summary
	)
	_world.clock.advance(60.0)
	_world.save.write(1)
	(
		assert_that(_world.save.summary(1))
		. is_equal(
			{
				"seconds": 60.0,
				"map": "",
				"zone": "",
				"pokedex": 0.0,
				"name": "Ludo 1",
				"girl": false,
				"party": [],
				"character": "",
				"badges": 0.0,
			}
		)
	)
	assert_that(_world.save.summary(2)).is_equal({})


func test_a_summary_names_the_player_the_zone_the_badges_and_the_sheet_shown() -> void:
	_world.trainer.girl = true
	_world.trainer.girl_name = "Lyra"
	for id: StringName in [&"badge_1", &"badge_4", &"badge_8"]:
		_world.trainer.give_badge(id)
	var zone := WgZone.new()
	zone.id = &"harbour"
	zone.name = "zone.harbour"
	_world.zones.register(zone)
	_world.map().zone = &"harbour"
	var sheets: Array[Texture2D] = []
	for name: String in ["own", "walk", "run", "set"]:
		var sheet := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
		sheet.take_over_path("res://tests/%s.png" % name)
		sheets.append(sheet)
	var player := WgWalker.new()
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	sprite.sheet = sheets[0]
	player.add_child(sprite)
	_world.maps.current.entities_node().add_child(player)
	player.set_process(false)
	_world.maps.traveller = player
	var summary: Dictionary = _world.save.summary_now()
	assert_array([summary["name"], summary["girl"], summary["badges"], summary["place"]]).is_equal(
		["Lyra", true, 3, "zone.harbour"]
	)
	assert_str(summary["character"]).is_equal("res://tests/own.png")
	# The look's walking sheet for the one played, even running; a sheet a
	# list set while it shows.
	var look := WgPlayerLook.new()
	look.boy.assign({&"walk": sheets[0]})
	look.girl.assign({&"walk": sheets[1], &"run": sheets[2]})
	_world.player_look.set_look(look)
	assert_str(_world.save.summary_now()["character"]).is_equal("res://tests/walk.png")
	_world.player_look.show_graphic(sheets[3])
	assert_str(_world.save.summary_now()["character"]).is_equal("res://tests/set.png")
	# The badges taken back, a zone without a name: 0 badges, no place.
	for id: StringName in [&"badge_1", &"badge_4", &"badge_8"]:
		_world.trainer.take_badge(id)
	zone.name = ""
	summary = _world.save.summary_now()
	assert_bool(summary.has("place")).is_false()
	assert_int(summary["badges"]).is_equal(0)


func test_a_summary_is_read_once_until_its_file_is_written_or_erased() -> void:
	var said := ["Ludo"]
	_world.hooks.add(
		&"save_summary",
		&"test",
		func(summary: Dictionary, _slot: int) -> Dictionary:
			summary["name"] = said[0]
			return summary
	)
	_world.save.write(1)
	var first := _world.save.summary(1)
	assert_str(first["name"]).is_equal("Ludo")
	assert_bool((_world.save.get(&"_summaries") as Dictionary).has(1)).is_true()
	# Given as a copy, read or kept: changing it changes nothing kept.
	first["name"] = "changed"
	var kept := _world.save.summary(1)
	kept["name"] = "changed"
	assert_str(_world.save.summary(1)["name"]).is_equal("Ludo")
	# Written again in the same second: read again.
	said[0] = "Alex"
	_world.save.write(1)
	assert_str(_world.save.summary(1)["name"]).is_equal("Alex")
	_world.save.erase(1)
	assert_that(_world.save.summary(1)).is_equal({})
	assert_bool((_world.save.get(&"_summaries") as Dictionary).has(1)).is_false()


func test_what_json_cannot_hold_refuses_the_write_and_leaves_the_old_file() -> void:
	_world.save.write(1)
	var before := FileAccess.get_file_as_string(_world.save.path_of(1))
	var bad := [{"at": Vector2(1, 2)}]
	_world.save.add_part(
		&"bad",
		func() -> Dictionary: return bad[0],
		func(_state: Dictionary) -> void: pass,
		func() -> void: pass
	)
	assert_bool(_world.save.write(1)).is_false()
	bad[0] = {"cells": [{"x": Vector2i.ONE}]}
	assert_bool(_world.save.write(1)).is_false()
	bad[0] = {}
	_world.hooks.add(
		&"save_summary",
		&"test",
		func(summary: Dictionary, _slot: int) -> Dictionary:
			summary[3] = "three"
			return summary
	)
	assert_bool(_world.save.write(1)).is_false()
	assert_str(FileAccess.get_file_as_string(_world.save.path_of(1))).is_equal(before)
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"ERROR part 'bad' cannot be written: .at is a Vector2",
				"ERROR part 'bad' cannot be written: .cells[0].x is a Vector2i",
				"ERROR the summary cannot be written: it has a key that is not a text: 3",
			]
		)
	)


func test_a_file_that_cannot_be_replaced_stays_as_it_was() -> void:
	var path := _world.save.path_of(1)
	DirAccess.make_dir_recursive_absolute(path + ".tmp")
	assert_bool(_world.save.write(1)).is_false()
	DirAccess.remove_absolute(path + ".tmp")
	DirAccess.make_dir_recursive_absolute(path + "/inside")
	assert_bool(_world.save.write(1)).is_false()
	assert_bool(FileAccess.file_exists(path + ".tmp")).is_false()
	assert_int(_world.save.slot).is_equal(0)
	assert_int(_world.logged.size()).is_equal(2)


func test_a_file_that_cannot_be_replaced_leaves_the_old_game_as_it_was() -> void:
	_world.story.set_flag(&"saved")
	assert_bool(_world.save.write(1)).is_true()
	var path := _world.save.path_of(1)
	var old := FileAccess.get_file_as_string(path)
	DirAccess.make_dir_recursive_absolute(path + ".tmp")
	_world.story.set_flag(&"later")
	assert_bool(_world.save.write(1)).is_false()
	DirAccess.remove_absolute(path + ".tmp")
	assert_str(FileAccess.get_file_as_string(path)).is_equal(old)
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_array([_world.story.has(&"saved"), _world.story.has(&"later")]).is_equal([true, false])


func test_the_options_are_not_saved_with_a_game() -> void:
	_world.options.add_option(&"pace", {"values": [1, 2], "default": 1})
	_world.options.set_value(&"pace", 1)
	assert_bool(_world.save.write(1)).is_true()
	_world.options.set_value(&"pace", 2)
	assert_bool(await _world.save.load_game(1)).is_true()
	assert_int(_world.options.value(&"pace")).is_equal(2)


func test_the_game_is_not_written_while_a_battle_is_open() -> void:
	_world.screens.set_scene(&"battle", _world.sandbox.scene("plain.tscn", WgScreen))
	var battle := _world.screens.open(&"battle", {})
	# A list running under the battle asks to save: refused, told.
	assert_bool(_world.save.write(1)).is_false()
	assert_array([_world.save.has(1), _events]).is_equal([false, []])
	assert_array(_world.logged).is_equal(["WARN the game is not written while a battle is open"])
	battle.close()
	assert_bool(_world.save.write(1)).is_true()


func test_erasing_empties_a_slot_and_the_game_played_keeps_its_own() -> void:
	_world.save.write(1)
	assert_bool(_world.save.erase(1)).is_true()
	assert_bool(_world.save.has(1)).is_false()
	assert_bool(_world.save.erase(1)).is_false()
	assert_int(_world.save.slot).is_equal(1)
	assert_array(_events).is_equal(["written 1", "erased 1"])


func test_a_bad_config_is_logged_and_corrected() -> void:
	_config({"slots": -1, "file": "saves/", "save_anywhere": true})
	var settings := _world.save.config()
	assert_int(settings.slots).is_equal(0)
	assert_str(settings.file).is_equal("saves/game")
	assert_bool(settings.save_anywhere).is_true()
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"WARN save.json: slots cannot be negative, got -1; using 0",
				"WARN save.json: file needs a file name, got 'saves/'; using saves/game",
			]
		)
	)


func test_a_game_launched_for_testing_writes_apart_from_the_player_s() -> void:
	var testing := World.Save.new(World.Paths.new(true), Log.new(), _world.config, _world.hooks)
	assert_str(testing.path_of(2)).is_equal(_world.sandbox.root + "saves/test_saves/game-2.json")
