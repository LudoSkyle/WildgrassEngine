extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const Options := preload("res://addons/wildgrass/options/options.gd")
const MenuStyleOption := preload("res://addons/wildgrass/options/menu_style_option.gd")
const Log := preload("res://addons/wildgrass/core/log/log.gd")

var _world: World
var _applied: Array = []


func before_test() -> void:
	_world = World.new(self)
	_applied = []


func after_test() -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_volume_db(bus, 0.0)
	AudioServer.set_bus_mute(bus, false)
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _record(value: Variant) -> void:
	_applied.append(value)


func _auto_run(options: Options) -> bool:
	return options.add_option(
		&"auto_run",
		{"values": [false, true], "default": false, "apply": _record, "texts": ["Off", "On"]}
	)


func _kept() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_world.options.file_path))


func test_each_change_applies_and_is_kept_then_comes_back_on_the_next_launch() -> void:
	var changes: Array[String] = []
	_world.options.changed.connect(
		func(id: StringName, value: Variant) -> void: changes.append("%s %s" % [id, value])
	)
	_auto_run(_world.options)
	assert_bool(_world.options.value(&"auto_run")).is_false()
	assert_bool(_world.options.set_value(&"auto_run", true)).is_true()
	assert_that(_kept()).is_equal({"auto_run": true})
	assert_array(changes).is_equal(["auto_run true"])
	var next := Options.new(World.Paths.new(false), Log.new(), _world.config)
	next.file_path = _world.options.file_path
	next.read()
	_auto_run(next)
	assert_bool(next.value(&"auto_run")).is_true()
	assert_array(_applied).is_equal([false, true, true])


func test_an_option_added_before_the_file_is_read_takes_its_kept_value_at_once() -> void:
	_world.sandbox.write_json("options.json", {"auto_run": true, "later": 3, "controls": {"a": 1}})
	_auto_run(_world.options)
	assert_array(_applied).is_equal([true])
	assert_bool(_world.options.value(&"auto_run")).is_true()
	_world.options.write()
	assert_that(_kept()).is_equal({"auto_run": true, "later": 3.0, "controls": {"a": 1.0}})


func test_each_first_need_of_the_kept_values_reads_them() -> void:
	var needs: Array[Callable] = [
		func(options: Options) -> void: assert_bool(options.was_kept(&"later")).is_true(),
		func(options: Options) -> void: assert_that(options.stored("later")).is_equal(3.0),
		func(options: Options) -> void: options.store("other", 1),
		func(options: Options) -> void: options.store("nothing", null),
		func(options: Options) -> void: options.write(),
	]
	for need: Callable in needs:
		_world.sandbox.write_json("options.json", {"later": 3})
		var options := Options.new(World.Paths.new(false), Log.new(), _world.config)
		options.file_path = _world.options.file_path
		need.call(options)
		options.write()
		assert_that(_kept().get("later")).is_equal(3.0)


func test_a_value_stored_or_taken_away_before_the_file_is_read_is_the_one_kept() -> void:
	_world.sandbox.write_json("options.json", {"later": 3})
	_world.options.store("later", 5)
	assert_int(_world.options.stored("later")).is_equal(5)
	var next := Options.new(World.Paths.new(false), Log.new(), _world.config)
	next.file_path = _world.options.file_path
	next.store("later", null)
	assert_object(next.stored("later")).is_null()


func test_a_change_not_kept_applies_and_waits_for_a_write() -> void:
	_auto_run(_world.options)
	assert_bool(_world.options.set_value(&"auto_run", true, false)).is_true()
	assert_array(_applied).is_equal([false, true])
	assert_bool(FileAccess.file_exists(_world.options.file_path)).is_false()
	_world.options.write()
	assert_that(_kept()).is_equal({"auto_run": true})


func test_wrong_options_and_values_are_refused_and_logged() -> void:
	var options := _world.options
	assert_bool(options.add_option(&"none", {"default": 1})).is_false()
	assert_bool(options.add_option(&"odd", {"values": [1, 2], "default": 3})).is_false()
	assert_bool(options.has_option(&"odd")).is_false()
	_auto_run(options)
	assert_bool(options.set_value(&"auto_run", 3)).is_false()
	assert_bool(options.set_value(&"nothing", 1)).is_false()
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"ERROR option 'none' needs values",
				"ERROR option 'odd': its default 3 is not among its values",
				"ERROR option 'auto_run': 3 is not among its values",
				"ERROR no option 'nothing'",
			]
		)
	)


func test_a_kept_value_no_longer_allowed_takes_the_default_and_unknown_ones_are_kept() -> void:
	_world.sandbox.write_json(
		"options.json", {"auto_run": "maybe", "pokedex_sort": "name", "frame": "gold"}
	)
	_world.options.read()
	_auto_run(_world.options)
	_world.options.add_option(&"frame", {"values": [], "default": ""})
	assert_bool(_world.options.value(&"auto_run")).is_false()
	_world.options.set_value(&"auto_run", true)
	assert_that(_kept()).is_equal({"auto_run": true, "pokedex_sort": "name", "frame": ""})
	_world.sandbox.write("options.json", "nope")
	_world.options.read()
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"WARN option 'auto_run': maybe is not among its values; using false",
				"ERROR options.json is not a JSON object; using the defaults",
			]
		)
	)


func test_the_config_orders_the_options_shown_skipping_unknown_ids_and_lone_values() -> void:
	_world.sandbox.write_json(
		"config/options.json",
		{
			"order":
			["volume", "battle_style", "auto_run", "message_frame", "message_speed", "language"]
		}
	)
	_world.options.add_engine_options(_world.dialogue, _world.texts)
	_auto_run(_world.options)
	assert_array(_world.options.shown()).is_equal([&"volume", &"auto_run", &"message_speed"])
	assert_str(_world.texts.label(_world.options.option(&"volume")["name"])).is_equal("Volume")


func test_the_message_speeds_and_the_first_one_come_from_the_config() -> void:
	_world.sandbox.write_json("config/dialogue.json", {"letters_per_second": 60})
	_world.sandbox.write_json(
		"config/options.json", {"message_speeds": [1, 2, 3, 4], "message_speed": 4}
	)
	var options := _world.options
	options.add_engine_options(_world.dialogue, _world.texts)
	assert_array(options.values_of(&"message_speed")).is_equal([1, 2, 3, 4])
	assert_int(options.value(&"message_speed")).is_equal(4)
	assert_float(_world.dialogue.letters_per_second).is_equal(240.0)
	# Slow, normal and fast name three speeds only; four show their number.
	assert_str(options.text_of(&"message_speed")).is_equal("4")
	options.set_value(&"message_speed", 1)
	assert_float(_world.dialogue.letters_per_second).is_equal(60.0)
	assert_str(options.text_of(&"message_speed")).is_equal("1")
	assert_array(_world.logged).is_empty()


func test_three_speeds_keep_their_words_whatever_their_numbers() -> void:
	_world.sandbox.write_json(
		"config/options.json", {"message_speeds": [1, 2, 3], "message_speed": 3}
	)
	_world.options.add_engine_options(_world.dialogue, _world.texts)
	assert_str(_world.texts.label(_world.options.text_of(&"message_speed"))).is_equal("Fast")
	assert_float(_world.dialogue.letters_per_second).is_equal(150.0)


func test_wrong_message_speeds_are_said_and_the_engine_s_used() -> void:
	for wrong: Array in [
		[[], 2, "got []; using [0.5, 1.0, 2.0]"],
		[[1, 0], 2, "got [1.0, 0.0]; using [0.5, 1.0, 2.0]"],
		[[1, -2, 3], 1, "got [1.0, -2.0, 3.0]; using [0.5, 1.0, 2.0]"],
	]:
		var config := WgOptionsConfig.new()
		var problems := config.load_data(
			{"message_speeds": wrong[0], "message_speed": wrong[1]}, "options.json"
		)
		assert_array([config.message_speeds, config.message_speed]).is_equal(
			[[0.5, 1.0, 2.0], wrong[1]]
		)
		assert_array(problems).is_equal(
			["options.json: message_speeds must be positive numbers, " + wrong[2]]
		)


func test_a_first_speed_past_the_speeds_is_said_and_brought_back_to_them() -> void:
	for wrong: Array in [[4, 3], [0, 1], [-1, 1]]:
		var config := WgOptionsConfig.new()
		var problems := config.load_data({"message_speed": wrong[0]}, "options.json")
		assert_int(config.message_speed).is_equal(wrong[1])
		assert_array(problems).is_equal(
			["options.json: message_speed must be 1 to 3, got %d; using %d" % [wrong[0], wrong[1]]]
		)
	# The edges are speeds.
	for right: int in [1, 3]:
		assert_array(WgOptionsConfig.new().load_data({"message_speed": right}, "o")).is_empty()


func test_running_without_the_key_is_an_option_on_first_off_at_first_and_not_shown_by_default(
) -> void:
	var options := _world.options
	options.add_engine_options(_world.dialogue, _world.texts)
	options.add_run_option(_world.walkers)
	assert_array(options.values_of(&"auto_run")).is_equal([true, false])
	assert_bool(_world.walkers.auto_run).is_false()
	assert_str(_world.texts.label(options.text_of(&"auto_run"))).is_equal("OFF")
	assert_bool(options.shown().has(&"auto_run")).is_false()
	options.set_value(&"auto_run", true)
	assert_bool(_world.walkers.auto_run).is_true()
	assert_str(_world.texts.label(options.text_of(&"auto_run"))).is_equal("ON")
	assert_str(_world.texts.label(options.option(&"auto_run")["name"])).is_equal("Auto Run")
	options.set_value(&"auto_run", false)
	assert_bool(_world.walkers.auto_run).is_false()


func test_the_battle_style_switch_first_and_at_first_asks_to_switch_set_does_not() -> void:
	var options := _world.options
	options.add_engine_options(_world.dialogue, _world.texts)
	options.add_battle_style_option(_world.battles)
	assert_array(options.values_of(&"battle_style")).is_equal([true, false])
	assert_bool(_world.battles.offers_switch).is_true()
	assert_str(_world.texts.label(options.text_of(&"battle_style"))).is_equal("SWITCH")
	assert_str(_world.texts.label(options.option(&"battle_style")["name"])).is_equal("BATTLE STYLE")
	assert_str(_world.texts.label(options.option(&"battle_style")["description"])).starts_with(
		"You can choose whether to be asked"
	)
	# Shown by default, after the frame.
	assert_bool(options.shown().has(&"battle_style")).is_true()
	var order := WgOptionsConfig.new().order
	assert_int(order.find("battle_style")).is_equal(order.find("message_frame") + 1)
	options.set_value(&"battle_style", false)
	assert_bool(_world.battles.offers_switch).is_false()
	assert_str(_world.texts.label(options.text_of(&"battle_style"))).is_equal("SET")
	options.set_value(&"battle_style", true)
	assert_bool(_world.battles.offers_switch).is_true()


# The game's menus listed in the config, the first at first; the one
# picked is the menu the screens open, from then on.
func test_the_menu_style_lists_the_config_s_menus_and_opens_the_one_picked() -> void:
	var studio := "res://addons/wildgrass/studio/look/studio_menu_screen.tscn"
	var column := "res://addons/wildgrass/studio/look/studio_column_menu_screen.tscn"
	_world.sandbox.write_json(
		"config/options.json",
		{
			"menu_styles":
			[
				{"name": "Modern", "scene": studio},
				{"name": "Lost"},
				{"name": "Classic", "scene": column}
			]
		}
	)
	var options := _world.options
	options.add_engine_options(_world.dialogue, _world.texts)
	MenuStyleOption.add(options, _world.screens)
	assert_array(options.values_of(&"menu_style")).is_equal([studio, column])
	assert_str(options.text_of(&"menu_style")).is_equal("Modern")
	assert_str(_world.screens.scene_path(&"menu")).is_equal(studio)
	assert_str(_world.texts.label(options.option(&"menu_style")["name"])).is_equal("MENU STYLE")
	assert_bool(options.shown().has(&"menu_style")).is_true()
	options.set_value(&"menu_style", column)
	assert_str(_world.screens.scene_path(&"menu")).is_equal(column)
	assert_str(options.text_of(&"menu_style")).is_equal("Classic")
	assert_array(_world.logged).is_equal(
		['WARN options.json: a menu style needs a scene, got { "name": "Lost" }; skipped']
	)


# One menu or none: nothing to pick, no option, the menu the project's.
func test_one_menu_style_or_none_adds_no_option() -> void:
	for styles: Array in [[], [{"name": "Modern", "scene": "res://menu.tscn"}]]:
		(_world.config.get_config(&"options") as WgOptionsConfig).menu_styles = styles
		MenuStyleOption.add(_world.options, _world.screens)
		assert_bool(_world.options.option(&"menu_style").is_empty()).is_true()
	assert_str(_world.screens.scene_path(&"menu")).is_equal(
		"res://addons/wildgrass/menu/menu_screen.tscn"
	)


func test_a_value_shows_its_text_else_its_format_else_itself() -> void:
	_world.options.add_engine_options(_world.dialogue, _world.texts)
	_auto_run(_world.options)
	_world.options.add_option(&"count", {"values": [1, 2], "default": 2})
	assert_str(_world.options.text_of(&"auto_run")).is_equal("Off")
	_world.options.set_value(&"volume", 35)
	assert_str(_world.options.text_of(&"volume")).is_equal("35%")
	assert_str(_world.options.text_of(&"count")).is_equal("2")
	assert_str(_world.texts.label(_world.options.text_of(&"message_speed"))).is_equal("Normal")


func test_the_engine_s_options_apply_to_the_dialogue_the_sound_and_the_language() -> void:
	_world.sandbox.write_json(
		"config/dialogue.json",
		{
			"letters_per_second": 40,
			"frames":
			[
				{"style": "", "name": "Plain"},
				{"style": "gold", "name": "Gold"},
				{"name": "no style"}
			]
		}
	)
	_world.sandbox.write_json(
		"config/language.json", {"choosable": ["en", "fr"], "names": ["English", "Français"]}
	)
	var options := _world.options
	options.add_engine_options(_world.dialogue, _world.texts)
	assert_float(_world.dialogue.letters_per_second).is_equal(40.0)
	options.set_value(&"message_speed", 1)
	assert_float(_world.dialogue.letters_per_second).is_equal(20.0)
	options.set_value(&"message_speed", 3)
	assert_float(_world.dialogue.letters_per_second).is_equal(80.0)
	assert_array(options.values_of(&"message_frame")).is_equal(["", "gold"])
	options.set_value(&"message_frame", "gold")
	assert_str(_world.dialogue.style).is_equal("gold")
	assert_str(options.text_of(&"message_frame")).is_equal("Gold")
	var bus := AudioServer.get_bus_index(&"Master")
	options.set_value(&"volume", 50)
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_bool(AudioServer.is_bus_mute(bus)).is_false()
	options.set_value(&"volume", 0)
	assert_bool(AudioServer.is_bus_mute(bus)).is_true()
	options.set_value(&"language", "fr")
	assert_str(_world.texts.language).is_equal("fr")
	assert_str(options.text_of(&"language")).is_equal("Français")
	assert_array(options.shown()).is_equal([&"message_speed", &"message_frame", &"language"])
	assert_array(_world.logged).is_equal(
		['WARN dialogue.json: frames: a frame needs a style, got {"name":"no style"}']
	)


func test_a_frame_list_with_no_plain_frame_has_its_first_frame_by_default() -> void:
	_world.sandbox.write_json(
		"config/dialogue.json",
		{"frames": [{"style": "message", "name": "X/Y"}, {"style": "m_1", "name": "Gold"}]}
	)
	_world.options.add_engine_options(_world.dialogue, _world.texts)
	assert_str(_world.options.value(&"message_frame")).is_equal("message")
	assert_str(_world.dialogue.style).is_equal("message")
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("message_frame"))
		)
		. is_empty()
	)
