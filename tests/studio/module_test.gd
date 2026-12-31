extends GdUnitTestSuite

# The Studio layer as an import module (feature 10 bis): found by the
# engine, its folders' kinds, installed on a Studio project from the start,
# its public classes all in its own folder.

const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const RecordingDisplay := preload("res://tests/support/recording_display.gd")
const _Modules := preload("res://addons/wildgrass/core/modules/modules.gd")
const FOLDER := "res://addons/wildgrass/studio/"
const StudioModule := preload("res://addons/wildgrass/studio/wildgrass_module.gd")
const StudioFollowers := preload("res://addons/wildgrass/studio/studio_followers.gd")

var _sandbox: Sandbox


func before_test() -> void:
	_sandbox = Sandbox.new()
	_sandbox.use_data_folder()


func after_test() -> void:
	_sandbox.cleanup()


func _start_engine() -> _Engine:
	var engine: _Engine = auto_free(_Engine.new())
	engine.log.echo = false
	return engine


func test_the_engine_finds_the_layer_with_its_folders() -> void:
	assert_bool(FOLDER in _Modules.folders()).is_true()
	assert_str(WgPathsService.defaults()[&"data"]).is_equal("res://Data/")
	assert_str(WgPathsService.defaults()[&"studio"]).is_equal("res://")


func test_a_studio_project_is_read_through_the_layer_from_the_start() -> void:
	_sandbox.set_setting("wildgrass/services/display", "res://tests/support/recording_display.gd")
	_sandbox.set_setting("wildgrass/paths/studio", _sandbox.root)
	_sandbox.write("project.studio", "{}")
	_sandbox.write_json(
		"Data/configs/display_config.json", {"klass": "Configs::Project::Display", "windowScale": 4}
	)
	var engine := _start_engine()
	add_child(engine)
	var module := engine.module(&"studio")
	assert_bool(module.is_installed()).is_true()
	var display := engine.display as RecordingDisplay
	assert_array(display.applied).has_size(1)
	assert_int(display.applied[0].window_scale).is_equal(4)
	module.stop()


func test_a_module_is_started_before_the_data_is_read_so_its_items_are_read_too() -> void:
	_sandbox.set_setting("wildgrass/paths/studio", _sandbox.root)
	_sandbox.write("project.studio", "{}")
	_sandbox.write_json(
		"Data/Studio/items/stardust.json", {"klass": "Item", "id": 90, "dbSymbol": "stardust"}
	)
	var engine := _start_engine()
	add_child(engine)
	await engine.data.wait()
	assert_array(engine.items.source_ids()).is_empty()
	assert_bool(engine.items.has(&"stardust")).is_true()
	engine.module(&"studio").stop()


func test_another_project_leaves_the_layer_uninstalled() -> void:
	_sandbox.set_setting("wildgrass/paths/studio", _sandbox.root)
	var engine := _start_engine()
	assert_bool(engine.module(&"studio").is_installed()).is_false()


func test_where_studio_s_scripts_run_user_data_keeps_each_battle_against_a_roamer() -> void:
	# A game made of a Studio project: not one itself, its context Studio's
	# or made from it.
	var context := _sandbox.write(
		"game_context.gd", 'extends "res://addons/wildgrass/studio/studio_script_context.gd"\n'
	)
	for path: String in ["res://addons/wildgrass/studio/studio_script_context.gd", context]:
		_sandbox.set_setting(WgScriptContext.SETTING, path)
		var engine := _start_engine()
		add_child(engine)
		var module := engine.module(&"studio") as StudioModule
		assert_bool(module.is_installed()).is_false()
		assert_object(module.user_data).is_not_null()
		var fought := engine.encounters.roaming.fought
		assert_bool(fought.is_connected(module.user_data.keep_roamer)).is_true()
		module.stop()
		assert_object(module.user_data).is_null()
		assert_array(fought.get_connections()).is_empty()
		remove_child(engine)


func test_where_studio_s_scripts_run_a_loaded_game_s_look_is_found_again() -> void:
	var context := _sandbox.write(
		"game_context.gd", 'extends "res://addons/wildgrass/studio/studio_script_context.gd"\n'
	)
	for path: String in ["res://addons/wildgrass/studio/studio_script_context.gd", context]:
		_sandbox.set_setting(WgScriptContext.SETTING, path)
		var engine := _start_engine()
		add_child(engine)
		var module := engine.module(&"studio") as StudioModule
		assert_bool(engine.hooks.has(&"save_upgrade", &"wildgrass_studio_look")).is_true()
		module.stop()
		assert_bool(engine.hooks.has(&"save_upgrade", &"wildgrass_studio_look")).is_false()
		remove_child(engine)
	for path: String in ["", "res://addons/wildgrass/events/script_context.gd"]:
		_sandbox.set_setting(WgScriptContext.SETTING, path)
		var engine := _start_engine()
		add_child(engine)
		assert_bool(engine.hooks.has(&"save_upgrade", &"wildgrass_studio_look")).is_false()
		remove_child(engine)


func test_in_a_game_made_of_a_studio_project_studio_s_switches_and_variables_are_bound() -> void:
	var context := _sandbox.write(
		"game_context.gd", 'extends "res://addons/wildgrass/studio/studio_script_context.gd"\n'
	)
	_sandbox.set_setting(WgScriptContext.SETTING, context)
	var engine := _start_engine()
	add_child(engine)
	var module := engine.module(&"studio") as StudioModule
	assert_bool(module.is_installed()).is_false()
	engine.save.new_game()
	assert_bool(engine.followers.enabled).is_false()
	assert_bool(engine.followers.follow_party).is_true()
	engine.story.set_flag(&"switch_19")
	engine.story.set_value(&"variable_19", 2)
	assert_bool(engine.followers.enabled).is_true()
	assert_int(engine.followers.pokemon_count).is_equal(2)
	assert_bool(engine.hooks.has(&"interact", &"wildgrass_studio")).is_true()
	# The rest of Studio's switches and variables too: the clock, the
	# gender, the Pokédex's counts, diving, the paths' costs.
	engine.story.clear_flag(&"switch_7")
	engine.story.set_value(&"variable_10", 9)
	assert_int(engine.daytime.clock_minute).is_equal(9 * 60)
	engine.story.set_flag(&"switch_1")
	assert_bool(engine.trainer.girl).is_true()
	assert_int(engine.story.value(&"variable_1")).is_equal(engine.trainer.id)
	assert_bool(engine.hooks.has(&"interact", &"wildgrass_studio_dive")).is_true()
	assert_bool(engine.hooks.has(&"path_cost", &"wildgrass_studio_bindings")).is_true()
	module.stop()
	# Given back: switch 19 a flag of the story's own again.
	engine.story.clear_flag(&"switch_19")
	assert_bool(engine.followers.enabled).is_true()
	assert_bool(engine.hooks.has(&"interact", &"wildgrass_studio")).is_false()
	assert_bool(engine.hooks.has(&"interact", &"wildgrass_studio_dive")).is_false()
	assert_bool(engine.hooks.has(&"path_cost", &"wildgrass_studio_bindings")).is_false()
	assert_array(engine.save.new_game_started.get_connections()).has_size(1)
	remove_child(engine)


func test_a_studio_project_binds_the_followers_once_given_back_when_it_stops() -> void:
	_sandbox.set_setting("wildgrass/paths/studio", _sandbox.root)
	_sandbox.write("project.studio", "{}")
	var engine := _start_engine()
	add_child(engine)
	var module := engine.module(&"studio")
	assert_bool(module.is_installed()).is_true()
	assert_int(_followers_listening(engine)).is_equal(1)
	module.stop()
	assert_int(_followers_listening(engine)).is_equal(0)
	remove_child(engine)


## How many of Studio's followers' bindings listen to `engine`'s new games.
func _followers_listening(engine: _Engine) -> int:
	var count := 0
	for connection: Dictionary in engine.save.new_game_started.get_connections():
		var target := (connection["callable"] as Callable).get_object()
		if target != null and target.get_script() == StudioFollowers:
			count += 1
	return count


func test_elsewhere_switch_19_is_only_the_story_s() -> void:
	for path: String in ["", "res://addons/wildgrass/events/script_context.gd"]:
		_sandbox.set_setting(WgScriptContext.SETTING, path)
		var engine := _start_engine()
		add_child(engine)
		engine.save.new_game()
		engine.followers.enabled = false
		engine.story.set_flag(&"switch_19")
		assert_bool(engine.followers.enabled).is_false()
		assert_bool(engine.followers.follow_party).is_false()
		remove_child(engine)


func test_elsewhere_nothing_listens_to_the_roamers() -> void:
	# No context, or the engine's own.
	for path: String in ["", "res://addons/wildgrass/events/script_context.gd"]:
		_sandbox.set_setting(WgScriptContext.SETTING, path)
		var engine := _start_engine()
		add_child(engine)
		assert_object((engine.module(&"studio") as StudioModule).user_data).is_null()
		assert_array(engine.encounters.roaming.fought.get_connections()).is_empty()
		remove_child(engine)


func test_the_layer_declares_exactly_its_public_classes_in_its_folder() -> void:
	var names: Array[String] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if str(entry["path"]).begins_with(FOLDER):
			names.append(str(entry["class"]))
	names.sort()
	assert_array(names).is_equal(
		[
			"WgStudioBagScreen",
			"WgStudioBattleScreen",
			"WgStudioBattleTransition",
			"WgStudioBattleVs",
			"WgStudioBoxDetails",
			"WgStudioBoxPlace",
			"WgStudioBoxesScreen",
			"WgStudioColumnMenuScreen",
			"WgStudioConfig",
			"WgStudioControlsScreen",
			"WgStudioCreditsScreen",
			"WgStudioDebugScreen",
			"WgStudioEvolutionScreen",
			"WgStudioFieldMoveScreen",
			"WgStudioGraveyardScreen",
			"WgStudioHallOfFameScreen",
			"WgStudioHatchingScreen",
			"WgStudioItemReveal",
			"WgStudioLevelUpScreen",
			"WgStudioLocationBanner",
			"WgStudioLookConfig",
			"WgStudioMenuScreen",
			"WgStudioMessageBox",
			"WgStudioMiningScreen",
			"WgStudioMoveReminderScreen",
			"WgStudioMoveTeachingScreen",
			"WgStudioMysteryGiftOnlineScreen",
			"WgStudioMysteryGiftOpeningScreen",
			"WgStudioMysteryGiftReceivedScreen",
			"WgStudioMysteryGiftScreen",
			"WgStudioNamingScreen",
			"WgStudioOptionsScreen",
			"WgStudioPartyPlace",
			"WgStudioPartyScreen",
			"WgStudioPicturePuzzleScreen",
			"WgStudioPokedexEntryScreen",
			"WgStudioPokedexScreen",
			"WgStudioQuestBanner",
			"WgStudioQuestBookScreen",
			"WgStudioSaveScreen",
			"WgStudioSaveSlotsScreen",
			"WgStudioService",
			"WgStudioShopScreen",
			"WgStudioShortcutsScreen",
			"WgStudioSlotMachineScreen",
			"WgStudioSummaryScreen",
			"WgStudioTimer",
			"WgStudioTrainerCardScreen",
			"WgStudioVoltorbFlipScreen",
			"WgStudioWorldMapScreen"
		]
	)


## Every file of the engine under `folder`, the layer's left out.
static func _engine_files(folder: String) -> Array[String]:
	var files: Array[String] = []
	for name: String in DirAccess.get_files_at(folder):
		if name.get_extension() in ["gd", "tscn", "tres"]:
			files.append(folder.path_join(name))
	for sub: String in DirAccess.get_directories_at(folder):
		var path := folder.path_join(sub)
		if path + "/" != FOLDER:
			files.append_array(_engine_files(path))
	return files


func test_no_engine_file_outside_the_layer_names_it_or_one_of_its_classes() -> void:
	var names: Array[String] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if str(entry["path"]).begins_with(FOLDER):
			names.append(str(entry["class"]))
	var naming := RegEx.create_from_string(
		"addons/wildgrass/studio|\\b(%s)\\b" % "|".join(PackedStringArray(names))
	)
	var files := _engine_files("res://addons/wildgrass")
	assert_int(files.size()).is_greater(100)
	var found: Array[String] = []
	for path: String in files:
		var number := 0
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			number += 1
			if not line.strip_edges().begins_with("#") and naming.search(line) != null:
				found.append("%s:%d" % [path, number])
	assert_array(found).is_empty()
	# A name of the layer's in an engine line is seen.
	assert_object(naming.search("var box := WgStudioMessageBox.new()")).is_not_null()
