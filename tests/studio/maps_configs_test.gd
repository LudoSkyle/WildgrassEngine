extends GdUnitTestSuite

# Studio's maps made Godot maps (feature 10 ter), on a tiny Studio project the
# tests write: the game's configs the importer fills in, their other fields
# kept (map numbers, movement, rides, battles, options, berries, text
# colours, the start).

const World := preload("res://tests/studio/support/studio_maps_world.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const StudioMapConfigs := preload("res://addons/wildgrass/studio/studio_map_configs.gd")
const Writer := preload("res://tests/support/marshal_writer.gd")

var _world: World
var _data := ""
var _importer: StudioMaps


func before_test() -> void:
	_world = World.new(self)
	_data = _world.data
	_importer = _world.importer


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_the_map_numbers_and_warps_out_go_into_the_game_s_map_config_its_other_fields_kept(
) -> void:
	_world.sandbox.write_json(
		"Data/Studio/maps/harbour.json",
		{"klass": "Map", "id": 5, "dbSymbol": "harbour", "tiledFilename": "005 Harbour"}
	)
	_world.sandbox.write_json("config/map.json", {"tile_size": 32})
	_importer.config_folder = _world.sandbox.root + "config"
	assert_str(_importer.write_map_numbers()).is_equal(_world.sandbox.root + "config/map.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/map.json")
	)
	assert_dict(written).is_equal(
		{
			"tile_size": 32.0,
			"numbers": {"1": "map001", "2": "map002", "5": "harbour"},
			"links_off_flag": "switch_6",
			"fly_flag": "switch_20",
			"dig_flag": "switch_21",
			"way_back_values": ["variable_23", "variable_24", "variable_25"],
			"fly_event": 15.0,
			"fly_values": ["variable_26", "variable_27", "variable_28"],
			"link_overlap": 0.0,
			"transition_value": "variable_32",
			"transitions": {"1": "circle", "2": "sweep"},
			"zoom_flag": "switch_15"
		}
	)


func test_studio_s_old_map_links_setting_read_by_its_name_s_start_shares_three_cells() -> void:
	_importer.config_folder = _world.sandbox.root + "config"
	var prefix := StudioMapConfigs.OLD_LINKS_KEY_PREFIX
	var overlaps: Array = []
	for settings: Dictionary in [
		{prefix + "Name": "not a switch", prefix + "Style": true},
		{prefix + "Style": false},
		{"tilemapClass": "16"},
	]:
		_world.sandbox.write_json("Data/configs/display_config.json", {"tilemapSettings": settings})
		_importer.write_map_numbers()
		var written: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(_world.sandbox.root + "config/map.json")
		)
		overlaps.append(written["link_overlap"])
	assert_array(overlaps).is_equal([3.0, 0.0, 0.0])
	_world.sandbox.write_json("Data/configs/display_config.json", {prefix + "Style": true})
	assert_bool(_importer.configs.old_links()).is_true()


func test_studio_s_paces_and_cadence_go_into_the_movement_config_its_other_fields_kept() -> void:
	_world.sandbox.write_json("config/movement.json", {"walk_pace": 5, "patience": 1})
	_importer.config_folder = _world.sandbox.root + "config"
	assert_str(_importer.write_movement()).is_equal(_world.sandbox.root + "config/movement.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/movement.json")
	)
	(
		assert_array(
			[
				written["walk_pace"],
				written["run_pace"],
				written["patience"],
				written["cadence"][2][0],
				written["landing_particle"]
			]
		)
		. is_equal([3.75, 7.5, 1.0, 3.75, "dust"])
	)
	assert_float(written["cadence"][2][1]).is_equal_approx(60.0 / 9.0, 0.0001)
	(
		assert_array(
			[written["swamp_paces"], written["swamp_stuck_chance"], written["swamp_stuck_turns"]]
		)
		. is_equal([[1.875, 0.9375], 0.5, {"x": 4.0, "y": 7.0}])
	)
	assert_array([written["stairs_factor"], written["stairs_slowest"]]).is_equal([0.5, 0.9375])
	# The running shoes: switch 53.
	assert_str(written["run_condition"]).is_equal("switch_53")


# An imported game surfs as the reference: its common events, switch 4.
func test_the_surfing_events_go_into_the_ride_config_its_other_fields_kept() -> void:
	_world.sandbox.write_json("config/ride.json", {"paces": {"surf": 5.0}, "surf_event": 3})
	var configs := _world.sandbox.root + "config"
	assert_str(_importer.configs.write_ride(configs)).is_equal(configs + "/ride.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(configs + "/ride.json")
	)
	assert_dict(written).is_equal(
		{
			"paces": {"surf": 5.0},
			"surf_event": 9.0,
			"land_event": 10.0,
			"water_events": {"waterfall": 26.0, "whirlpool": 28.0},
			"surf_on_bump": "switch_4",
			"current_turns": "switch_54",
			"hole_event": 8.0,
			"hole_warps": {"7": [7.0, 0.0, 35.0]},
			"bike_condition": "switch_20|switch_21",
			"bike_flags": {"bike": "switch_23", "acro_bike": "switch_17"},
			"held_flag": "switch_76"
		}
	)


# An imported game's Nuzlocke mode reads the reference's switches 16 and 46.
func test_the_nuzlocke_switches_go_into_its_config_its_other_fields_kept() -> void:
	_world.sandbox.write_json("config/nuzlocke.json", {"duplicates_free": true})
	var configs := _world.sandbox.root + "config"
	assert_str(_importer.configs.write_nuzlocke(configs)).is_equal(configs + "/nuzlocke.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(configs + "/nuzlocke.json")
	)
	assert_dict(written).is_equal(
		{"duplicates_free": true, "on_flag": "switch_16", "defeat_allowed_flag": "switch_46"}
	)


# An imported game's Safari is the reference's variable 50 at 5.
func test_the_safari_s_variable_goes_into_its_config_its_other_fields_kept() -> void:
	_world.sandbox.write_json("config/safari.json", {"balls": 20, "bait_picture": "mine.png"})
	var configs := _world.sandbox.root + "config"
	assert_str(_importer.configs.write_safari(configs)).is_equal(configs + "/safari.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(configs + "/safari.json")
	)
	assert_dict(written).is_equal(
		{
			"balls": 20.0,
			"bait_picture": "mine.png",
			"mode_variable": "variable_50",
			"mode_number": 5.0
		}
	)


# An imported game's particles take their set from variable 9, and its
# reflections are the reference's, as the Studio layer gives them.
func test_the_particles_set_and_the_reflections_go_into_their_configs_other_fields_kept() -> void:
	_world.sandbox.write_json("config/particles.json", {"set_format": "mine_%d"})
	_world.sandbox.write_json("config/reflections.json", {"tint": "#102030"})
	var configs := _world.sandbox.root + "config"
	assert_str(_importer.configs.write_particles_config(configs)).is_equal(
		configs + "/particles.json"
	)
	assert_str(_importer.configs.write_reflections(configs)).is_equal(configs + "/reflections.json")
	(
		assert_dict(JSON.parse_string(FileAccess.get_file_as_string(configs + "/particles.json")))
		. is_equal({"set_value": "variable_9", "set_format": "terrain_%d"})
	)
	(
		assert_dict(JSON.parse_string(FileAccess.get_file_as_string(configs + "/reflections.json")))
		. is_equal({"tint": "#102030", "style": "under_tiles", "off_condition": "switch_51"})
	)


# An imported game's Flash grows the player's light while switch 55 holds.
func test_flash_s_switch_goes_into_the_lights_config_its_other_fields_kept() -> void:
	_world.sandbox.write_json("config/lights.json", {"flash_scale": 3.0})
	var configs := _world.sandbox.root + "config"
	assert_str(_importer.configs.write_lights(configs)).is_equal(configs + "/lights.json")
	(
		assert_dict(JSON.parse_string(FileAccess.get_file_as_string(configs + "/lights.json")))
		. is_equal({"flash_scale": 3.0, "flash_flag": "switch_55"})
	)


# An imported game's Pokédex lists the species seen and shows in the menu
# while the reference's switch 100 is on.
func test_the_pokedex_s_list_and_menu_switch_go_into_its_config_its_other_fields_kept() -> void:
	_world.sandbox.write_json("config/pokedex.json", {"dexes": ["mine"]})
	var configs := _world.sandbox.root + "config"
	assert_str(_importer.configs.write_pokedex(configs)).is_equal(configs + "/pokedex.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(configs + "/pokedex.json")
	)
	assert_dict(written).is_equal({"dexes": ["mine"], "seen_only": true, "condition": "switch_100"})


# An imported game runs without the Studio layer: its battles read the
# reference's switches and variables from the file the importer writes.
func test_the_battles_switches_and_return_point_go_into_the_battle_config_its_other_fields_kept(
) -> void:
	_world.sandbox.write_json(
		"config/battle.json", {"payout": [10, 20], "no_escape_flag": "switch_9"}
	)
	_importer.config_folder = _world.sandbox.root + "config"
	assert_str(_importer.write_battle()).is_equal(_world.sandbox.root + "config/battle.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/battle.json")
	)
	(
		assert_array(
			[
				written["payout"],
				written["no_escape_flag"],
				written["no_experience_flag"],
				written["return_map_variable"],
				written["return_x_variable"],
				written["return_y_variable"],
				written["defeat_common_event"],
				written["transition_variable"],
				written["wild_ally_variable"],
				written["wild_second_ally_variable"],
				written["wild_ally_format"]
			]
		)
		. is_equal(
			[
				[10.0, 20.0],
				"switch_41",
				"switch_42",
				"variable_47",
				"variable_48",
				"variable_49",
				3.0,
				"variable_31",
				"variable_36",
				"variable_38",
				"trainer_%d"
			]
		)
	)
	# A battle's result, its switch (step 10): a catch its own.
	assert_dict(written["result_flags"]).is_equal(
		{
			"won": "switch_37",
			"lost": "switch_36",
			"fled": "switch_35",
			"blown_away": "switch_35",
			"foe_fled": "switch_34",
			"caught": "switch_38"
		}
	)
	# A file that is not a JSON object stays as it is, said.
	_world.sandbox.write("config/battle.json", "[1]")
	assert_str(_importer.write_battle()).is_empty()
	assert_str(FileAccess.get_file_as_string(_world.sandbox.root + "config/battle.json")).is_equal(
		"[1]"
	)
	assert_array(_importer.problems).contains(
		[
			(
				_world.sandbox.root
				+ "config/battle.json: not a JSON object, the battles' switches not written"
			)
		]
	)


# Ludovic's choice: Studio's order, its one volume shown as the three, its
# screen's scale not shown, the language last; its message speeds, 60
# letters a second times 1 to 3, the third at first.
func test_studio_s_options_and_message_speeds_go_into_the_options_and_dialogue_configs() -> void:
	_world.sandbox.write_json(
		"Data/configs/game_options_config.json",
		{
			"klass": "Configs::Project::GameOptions",
			"order":
			[
				"message_speed",
				"message_frame",
				"volume",
				"battle_animation",
				"battle_style",
				"screen_scale"
			]
		}
	)
	_world.sandbox.write_json("config/options.json", {"order": ["language"], "kept": 1})
	_world.sandbox.write_json(
		"config/dialogue.json", {"letters_per_second": 50, "scroll_speed": 30}
	)
	var configs := _world.sandbox.root + "config"
	assert_str(_importer.configs.write_options(configs)).is_equal(configs + "/options.json")
	var options: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(configs + "/options.json")
	)
	assert_array(options["order"]).is_equal(
		[
			"message_speed",
			"message_frame",
			"menu_style",
			"music_volume",
			"effects_volume",
			"cries_volume",
			"battle_animation",
			"battle_style",
			"language",
			"controls"
		]
	)
	assert_array([options["message_speeds"], options["message_speed"], options["kept"]]).is_equal(
		[[1.0, 2.0, 3.0], 3.0, 1.0]
	)
	var dialogue: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(configs + "/dialogue.json")
	)
	assert_array([dialogue["letters_per_second"], dialogue["scroll_speed"]]).is_equal([60.0, 30.0])
	assert_array(_importer.problems).is_empty()


func test_without_studio_s_order_the_game_s_is_kept_and_a_broken_one_is_said() -> void:
	_world.sandbox.write_json("config/options.json", {"order": ["language"]})
	var configs := _world.sandbox.root + "config"
	assert_str(_importer.configs.write_options(configs)).is_equal(configs + "/options.json")
	var options: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(configs + "/options.json")
	)
	assert_array([options["order"], options["message_speed"]]).is_equal([["language"], 3.0])
	assert_array(_importer.problems).is_empty()
	# A broken one: the game's order kept, Studio's speeds written all the same.
	_world.sandbox.write("Data/configs/game_options_config.json", "[1]")
	_world.sandbox.write_json("config/options.json", {"order": ["language"]})
	assert_str(_importer.configs.write_options(configs)).is_equal(configs + "/options.json")
	options = JSON.parse_string(FileAccess.get_file_as_string(configs + "/options.json"))
	assert_array([options["order"], options["message_speed"]]).is_equal([["language"], 3.0])
	assert_array(_importer.problems).is_equal(
		[
			(
				_data.path_join("configs/game_options_config.json")
				+ ": not a JSON object, Studio's order not written"
			)
		]
	)


func test_studio_s_berry_trees_sheets_are_copied_and_named_in_the_berries_config() -> void:
	_importer.config_folder = _world.sandbox.root + "config"
	_importer._events_reader().sheets_folder = _world.sandbox.root + "graphics/game_characters"
	assert_str(_importer.write_berries()).is_empty()
	for name: String in ["Z_BP", "z_b155", "z_b686", "z_bush", "npc"]:
		_world.sandbox.write("graphics/characters/%s.png" % name, name)
	assert_str(_importer.write_berries()).is_equal(_world.sandbox.root + "config/berries.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/berries.json")
	)
	var folder := _world.sandbox.root + "graphics/game_characters/"
	assert_dict(written).is_equal(
		{"planted_sheet": folder + "Z_BP.png", "sheets": folder + "z_b{number}.png"}
	)
	var copied := Array(DirAccess.get_files_at(folder))
	copied.sort()
	assert_array(copied).is_equal(["Z_BP.png", "z_b155.png", "z_b686.png"])
	assert_str(FileAccess.get_file_as_string(folder + "z_b155.png")).is_equal("z_b155")


func test_studio_s_text_colors_go_into_the_dialogue_config_its_other_fields_kept() -> void:
	_world.sandbox.write_json("config/dialogue.json", {"letters_per_second": 30})
	_importer.config_folder = _world.sandbox.root + "config"
	assert_str(_importer.write_text_colors()).is_equal("")
	var colors := Image.create(2, 3, false, Image.FORMAT_RGBA8)
	colors.fill(Color.WHITE)
	colors.set_pixel(1, 1, Color8(255, 0, 0))
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "graphics/windowskins")
	colors.save_png(_world.sandbox.root + "graphics/windowskins/_colors.png")
	assert_str(_importer.write_text_colors()).is_equal(_world.sandbox.root + "config/dialogue.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/dialogue.json")
	)
	assert_dict(written).is_equal({"letters_per_second": 30.0, "colors": ["#ffffff", "#ff0000"]})


func test_a_new_game_starts_where_studio_s_does_the_title_config_s_other_fields_kept() -> void:
	var file := FileAccess.open(_data + "System.rxdata", FileAccess.WRITE)
	file.store_buffer(
		Writer.bytes_of({"class": "RPG::System", "start_map_id": 2, "start_x": 16, "start_y": 17})
	)
	file.close()
	_world.sandbox.write_json(
		"config/title.json", {"name": "Test", "start_point": "Boat", "start_map": "map001"}
	)
	_importer.config_folder = _world.sandbox.root + "config"
	assert_str(_importer.write_start()).is_equal(_world.sandbox.root + "config/title.json")
	var written: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(_world.sandbox.root + "config/title.json")
	)
	assert_dict(written).is_equal(
		{
			"name": "Test",
			"start_map": "map002",
			"start_cell": {"x": 16.0, "y": 17.0},
			"start_direction": {"x": 0.0, "y": 1.0}
		}
	)
	file = FileAccess.open(_data + "System.rxdata", FileAccess.WRITE)
	file.store_buffer(
		Writer.bytes_of({"class": "RPG::System", "start_map_id": 9, "start_x": 1, "start_y": 1})
	)
	file.close()
	assert_str(_importer.write_start()).is_empty()
	(
		assert_bool(
			_importer.problems.has(
				"Studio's start map 9 is none of its maps: the start not written"
			)
		)
		. is_true()
	)
