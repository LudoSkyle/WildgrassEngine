extends GdUnitTestSuite

# Studio's credits (feature 11): its `credits_config` as the engine's
# `credits` config, and its script `$scene.call_scene(<module>::CreditScene)`
# then `force_save`: the credits, the game written, then the title.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	_world.save.threaded = false
	_world.screens.register(&"title", _world.sandbox.scene("title.tscn", RecordingScreen))


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


## Runs `source` as a list would, without waiting; its run, `[ended]` once
## done.
func _start(source: String, ended: Array) -> _Run:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	var running := func() -> void:
		await run.run_script(source)
		ended.append(true)
	running.call()
	return run


func test_studio_s_credits_config_becomes_the_engine_s() -> void:
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_world.sandbox.write_json(
		"Data/configs/credits_config.json",
		{
			"klass": "Configs::Project::Credits",
			"projectSplash": "team",
			"bgm": "audio/bgm/end.ogg",
			"lineHeight": 12,
			"scrollSpeed": 44,
			"leaderSpacing": 48,
			"chiefProjectTitle": "Chief",
			"chiefProjectName": "Dee",
			"leaders": [{"title": "Art", "name": "Ann"}, {"title": "Maps"}, "not a leader"],
			"gameCredits": "# Team\nAnn\n"
		}
	)
	_studio = StudioProject.install(_world)
	var credits := _world.config.get_config(&"credits") as WgCreditsConfig
	var root := _world.sandbox.root
	assert_str(credits.splash).is_equal(root + "graphics/titles/team.png")
	assert_str(String(credits.music)).is_equal(root + "audio/bgm/end.ogg")
	assert_int(credits.line_height).is_equal(12)
	assert_float(credits.speed).is_equal(44.0)
	assert_int(credits.leader_spacing).is_equal(48)
	assert_str(credits.chief_title).is_equal("Chief")
	assert_str(credits.chief_name).is_equal("Dee")
	assert_array(credits.leaders).is_equal(
		[{"title": "Art", "name": "Ann"}, {"title": "Maps", "name": ""}]
	)
	assert_str(credits.text).is_equal("# Team\nAnn\n")
	assert_array(_world.logged).is_empty()


func test_no_credits_config_leaves_the_engine_s_empty() -> void:
	_studio = StudioProject.install(_world)
	var credits := _world.config.get_config(&"credits") as WgCreditsConfig
	assert_str(credits.splash).is_empty()
	assert_str(String(credits.music)).is_empty()
	assert_array(credits.leaders).is_empty()
	assert_str(credits.text).is_empty()


func test_the_credits_then_force_save_write_the_game_as_they_end_then_the_title_follows() -> void:
	_world.sandbox.write_json("config/credits.json", {"text": "Thanks"})
	_world.story.set_flag(&"switch_5")
	var ended := []
	var run := _start('await credits()\nforce_save()\nset_flag(&"switch_6")', ended)
	await get_tree().process_frame
	var screen := _world.screens.top() as WgCreditsScreen
	assert_object(screen).is_not_null()
	assert_array(ended).is_empty()
	assert_bool(_world.save.has(1)).is_false()
	screen.advance(screen.length())
	for _frame in 2:
		await get_tree().process_frame
	assert_array(ended).is_equal([true])
	# Written quietly in the first slot, as the game was once they ended.
	assert_bool(_world.save.has(1)).is_true()
	# Then the title: the list ended, the maps dropped, the game reset.
	assert_bool(run.is_running()).is_false()
	assert_object(_world.maps.current).is_null()
	assert_bool(_world.screens.is_open(&"title")).is_true()
	assert_bool(_world.story.has(&"switch_5")).is_false()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	var flags: Array = saved["parts"]["story"]["flags"]
	assert_bool(flags.has("switch_5")).is_true()
	assert_bool(flags.has("switch_6")).is_false()
	# The player, dropped with the maps, is the test's to free.
	assert_bool(_world.player.is_inside_tree()).is_false()
	_world.player.free()


func test_with_threads_the_title_waits_for_the_game_written() -> void:
	_world.save.threaded = true
	_world.sandbox.write_json("config/credits.json", {"text": "Thanks"})
	_world.story.set_flag(&"switch_5")
	var titled := []
	_world.title.back_to_title.connect(
		func() -> void:
			titled.append(_world.save.is_writing())
			titled.append(FileAccess.file_exists(_world.save.path_of(1)))
	)
	_start('await credits()\nforce_save()\nset_flag(&"switch_6")', [])
	await get_tree().process_frame
	var screen := _world.screens.top() as WgCreditsScreen
	screen.advance(screen.length())
	for _frame in 2:
		await get_tree().process_frame
	# Written, its thread done, before the title shows.
	assert_array(titled).is_equal([false, true])
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(_world.save.path_of(1)))
	var flags: Array = saved["parts"]["story"]["flags"]
	assert_bool(flags.has("switch_5")).is_true()
	assert_bool(flags.has("switch_6")).is_false()
	_world.player.free()


func test_a_script_s_credits_with_nothing_to_show_end_at_once() -> void:
	var ended := []
	_start("await credits()", ended)
	await get_tree().process_frame
	assert_array(ended).is_equal([true])
	assert_object(_world.screens.top() as WgCreditsScreen).is_null()
	_world.player.free()


func test_force_save_writes_with_no_sound_even_with_saving_off_its_french_name_too() -> void:
	_world.story.set_flag(&"save_disabled")
	var written := []
	_world.save.written.connect(func(slot: int) -> void: written.append(slot))
	await _world.run_script("forcer_sauvegarde()")
	assert_bool(_world.save.has(1)).is_true()
	assert_array(written).is_empty()
	# The slot played, written again.
	_world.save.slot = 2
	await _world.run_script("force_save()")
	assert_bool(_world.save.has(2)).is_true()


func test_without_a_title_the_credits_end_the_script_goes_on_reported() -> void:
	_world.events.title = null
	_world.sandbox.write_json("config/credits.json", {"text": "Thanks"})
	var ended := []
	var run := _start("await credits()", ended)
	await get_tree().process_frame
	var screen := _world.screens.top() as WgCreditsScreen
	screen.advance(screen.length())
	for _frame in 2:
		await get_tree().process_frame
	assert_array(ended).is_equal([true])
	assert_bool(run.is_running()).is_true()
	assert_array(_world.logged_lines("the title after the credits")).has_size(1)
