extends GdUnitTestSuite

const Log := preload("res://addons/wildgrass/core/log/log.gd")
const ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")
const SelfClosingScreen := preload("res://tests/support/self_closing_screen.gd")
const PreparedScreen := preload("res://tests/support/prepared_screen.gd")
const UnpreparedControl := preload("res://tests/support/unprepared_control.gd")
const PreparedBanner := preload("res://tests/support/prepared_banner.gd")

var _sandbox: Sandbox
var _layer: Node
var _screens: ScreenRegistry
var _errors: Array[String]


func before_test() -> void:
	_sandbox = Sandbox.new()
	_layer = auto_free(Node.new())
	add_child(_layer)
	var logger := Log.new()
	logger.echo = false
	_errors = []
	logger.logged.connect(
		func(_level: Log.Level, _channel: StringName, message: String) -> void:
			_errors.append(message)
	)
	_screens = ScreenRegistry.new(logger, _layer)


func after_test() -> void:
	_screens.stop()
	PreparedScreen.prepared.clear()
	UnpreparedControl.prepared = 0
	PreparedBanner.prepared = 0
	_sandbox.cleanup()


func test_the_scene_set_during_play_wins_then_the_setting_then_the_default() -> void:
	_screens.register(&"bag", "res://default.tscn")
	assert_str(_screens.scene_path(&"bag")).is_equal("res://default.tscn")
	_sandbox.set_setting("wildgrass/screens/bag", "res://setting.tscn")
	assert_str(_screens.scene_path(&"bag")).is_equal("res://setting.tscn")
	_screens.set_scene(&"bag", "res://play.tscn")
	assert_str(_screens.scene_path(&"bag")).is_equal("res://play.tscn")
	_screens.set_scene(&"bag", "")
	assert_str(_screens.scene_path(&"bag")).is_equal("res://setting.tscn")


func test_open_passes_its_arguments_and_announces_the_screen() -> void:
	_screens.register(&"bag", _sandbox.scene("bag.tscn", RecordingScreen))
	var opened: Array[StringName] = []
	_screens.screen_opened.connect(
		func(screen_name: StringName, _screen: WgScreen) -> void: opened.append(screen_name)
	)
	var screen := _screens.open(&"bag", {"pocket": &"items"}) as RecordingScreen
	assert_dict(screen.opened_with).is_equal({"pocket": &"items"})
	assert_that(screen.screen_name).is_equal(&"bag")
	assert_object(screen.get_parent()).is_same(_layer)
	assert_array(opened).is_equal([&"bag"])


func test_open_returns_null_when_the_screen_cannot_be_opened() -> void:
	_screens.register(&"missing", _sandbox.root + "missing.tscn")
	_screens.register(&"plain", _sandbox.scene("plain.tscn"))
	assert_object(_screens.open(&"unknown")).is_null()
	assert_object(_screens.open(&"missing")).is_null()
	assert_object(_screens.open(&"plain")).is_null()
	assert_array(_errors).has_size(3)
	assert_int(_layer.get_child_count()).is_equal(0)


func test_only_the_top_screen_gets_input() -> void:
	var path := _sandbox.scene("s.tscn", RecordingScreen)
	_screens.register(&"a", path)
	_screens.register(&"b", path)
	var bottom := _screens.open(&"a") as RecordingScreen
	var top := _screens.open(&"b") as RecordingScreen
	var event := InputEventKey.new()
	assert_bool(_screens.handle_input(event)).is_true()
	assert_array(top.inputs).has_size(1)
	assert_array(bottom.inputs).is_empty()
	assert_int(bottom.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_DISABLED)
	assert_int(bottom.focus_behavior_recursive).is_equal(Control.FOCUS_BEHAVIOR_DISABLED)


func test_a_key_the_top_screen_lets_through_goes_to_the_one_below() -> void:
	var path := _sandbox.scene("s.tscn", RecordingScreen)
	for screen_name: StringName in [&"a", &"b", &"c"]:
		_screens.register(screen_name, path)
	var bottom := _screens.open(&"a") as RecordingScreen
	var middle := _screens.open(&"b") as RecordingScreen
	var top := _screens.open(&"c") as RecordingScreen
	top.takes = false
	middle.takes = false
	assert_bool(_screens.handle_input(InputEventKey.new())).is_false()
	top.through = true
	assert_bool(_screens.handle_input(InputEventKey.new())).is_false()
	middle.through = true
	assert_bool(_screens.handle_input(InputEventKey.new())).is_true()
	assert_bool(_screens.took_input()).is_true()
	assert_array([top.inputs.size(), middle.inputs.size(), bottom.inputs.size()]).is_equal(
		[3, 2, 1]
	)
	# One taken is not given further down.
	middle.takes = true
	_screens.handle_input(InputEventKey.new())
	assert_array([middle.inputs.size(), bottom.inputs.size()]).is_equal([3, 1])


func test_closing_the_top_screen_gives_input_back_to_the_one_below() -> void:
	var path := _sandbox.scene("s.tscn", RecordingScreen)
	_screens.register(&"a", path)
	_screens.register(&"b", path)
	var bottom := _screens.open(&"a") as RecordingScreen
	_screens.open(&"b").close()
	assert_object(_screens.top()).is_same(bottom)
	assert_int(bottom.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	assert_int(bottom.focus_behavior_recursive).is_equal(Control.FOCUS_BEHAVIOR_INHERITED)
	_screens.handle_input(InputEventKey.new())
	assert_array(bottom.inputs).has_size(1)


func test_closing_a_screen_below_keeps_the_top_one_active() -> void:
	var path := _sandbox.scene("s.tscn", RecordingScreen)
	_screens.register(&"a", path)
	_screens.register(&"b", path)
	var bottom := _screens.open(&"a")
	var top := _screens.open(&"b")
	bottom.close()
	assert_array(_screens.stack()).is_equal([top])
	assert_bool(_screens.is_open(&"a")).is_false()
	assert_int(top.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)


func test_close_runs_once_and_announces_it() -> void:
	_screens.register(&"bag", _sandbox.scene("bag.tscn", RecordingScreen))
	var screen := _screens.open(&"bag") as RecordingScreen
	var closed_names: Array[StringName] = []
	var closed_signals: Array[bool] = []
	_screens.screen_closed.connect(
		func(screen_name: StringName) -> void: closed_names.append(screen_name)
	)
	screen.closed.connect(func() -> void: closed_signals.append(true))
	screen.close()
	screen.close()
	assert_int(screen.close_calls).is_equal(1)
	assert_array(closed_signals).has_size(1)
	assert_array(closed_names).is_equal([&"bag"])
	assert_object(_screens.top()).is_null()


func test_without_screens_input_is_not_handled() -> void:
	assert_bool(_screens.handle_input(InputEventKey.new())).is_false()
	assert_bool(_screens.took_input()).is_false()


func test_input_a_screen_handled_is_marked_for_the_frame_even_once_it_closed() -> void:
	_screens.register(&"a", _sandbox.scene("s.tscn", RecordingScreen))
	var screen := _screens.open(&"a")
	assert_bool(_screens.took_input()).is_false()
	_screens.handle_input(InputEventKey.new())
	screen.close()
	assert_bool(_screens.took_input()).is_true()
	await get_tree().process_frame
	assert_bool(_screens.took_input()).is_false()


func test_a_screen_freed_without_close_still_closes() -> void:
	var path := _sandbox.scene("s.tscn", RecordingScreen)
	_screens.register(&"a", path)
	_screens.register(&"b", path)
	var bottom := _screens.open(&"a") as RecordingScreen
	var top := _screens.open(&"b")
	var closed_names: Array[StringName] = []
	_screens.screen_closed.connect(
		func(screen_name: StringName) -> void: closed_names.append(screen_name)
	)
	top.free()
	assert_array(closed_names).is_equal([&"b"])
	assert_object(_screens.top()).is_same(bottom)
	assert_bool(_screens.handle_input(InputEventKey.new())).is_true()
	assert_array(bottom.inputs).has_size(1)


func test_no_screen_opens_as_the_game_quits_and_one_does_once_the_tree_is_back() -> void:
	var game := Node.new()
	add_child(game)
	remove_child(_layer)
	game.add_child(_layer)
	_screens.watch_end(game)
	_screens.register(&"bag", _sandbox.scene("bag.tscn", RecordingScreen))
	var first := _screens.open(&"bag")
	var after: Array = []
	first.closed.connect(func() -> void: after.append(_screens.open(&"bag")))
	# Its tree goes, the screen with it, closed by nobody.
	remove_child(game)
	assert_array(after).is_equal([null])
	assert_array(_screens.stack()).is_empty()
	assert_array(_errors).is_empty()
	add_child(game)
	assert_object(_screens.open(&"bag")).is_not_null()
	game.free()


func test_a_screen_closing_itself_on_open_comes_back_closed_and_unannounced() -> void:
	_screens.register(&"empty", _sandbox.scene("empty.tscn", SelfClosingScreen))
	var opened: Array[StringName] = []
	_screens.screen_opened.connect(
		func(screen_name: StringName, _screen: WgScreen) -> void: opened.append(screen_name)
	)
	var screen := _screens.open(&"empty")
	assert_bool(screen.is_closed()).is_true()
	assert_array(opened).is_empty()
	assert_array(_screens.stack()).is_empty()


## Advances the registry a frame at a time until every screen is prepared,
## for 30 seconds by the clock at most: a busy machine reads slower. The
## number of preparations after each frame.
func _advance_until_prepared() -> Array[int]:
	var counts: Array[int] = []
	var deadline := Time.get_ticks_msec() + 30_000
	while not _screens.is_prepared() and Time.get_ticks_msec() < deadline:
		_screens.advance()
		counts.append(PreparedScreen.prepared.size())
		await get_tree().process_frame
	return counts


## A scene inheriting `base`, as Godot writes one: its root an instance of
## `base`, its script not set again.
func _inheriting(relative: String, base: String) -> String:
	return _sandbox.write(
		relative,
		(
			(
				'[gd_scene format=3]\n\n[ext_resource type="PackedScene" '
				+ 'path="%s" id="1"]\n\n[node name="Inheriting" '
				+ 'instance=ExtResource("1")]\n'
			)
			% base
		)
	)


func test_every_screen_known_is_read_at_start_once_a_scene_and_kept_after_it_closes() -> void:
	var shared := _sandbox.scene("bag.tscn", RecordingScreen)
	_screens.register(&"bag", shared)
	_screens.register(&"items", shared)
	var set_in_play := _sandbox.scene("party.tscn", RecordingScreen)
	# Set during play, under a name no one registered.
	_screens.set_scene(&"shop", set_in_play)
	var in_settings := _sandbox.scene("options.tscn", RecordingScreen)
	_sandbox.set_setting("wildgrass/screens/options", in_settings)
	_screens.prepare_all()
	await _advance_until_prepared()
	assert_array((_screens.get(&"_kept") as Dictionary).keys()).contains_exactly_in_any_order(
		[shared, set_in_play, in_settings]
	)
	_screens.open(&"bag").close()
	await get_tree().process_frame
	# Opened and closed, never read again.
	assert_bool(ResourceLoader.has_cached(shared)).is_true()


func test_each_screen_read_is_prepared_once_with_the_services_one_a_frame() -> void:
	var services := WgServices.new()
	_screens.services = services
	var base := _sandbox.scene("base.tscn", PreparedScreen)
	_screens.register(&"a", base)
	# Its root's script found down the scene it inherits.
	_screens.register(&"b", _inheriting("inheriting.tscn", base))
	_screens.register(&"c", _sandbox.scene("c.tscn", PreparedScreen))
	# Not a screen, or a screen without `_prepare()`: nothing to call.
	_screens.register(&"plain", _sandbox.scene("plain.tscn"))
	_screens.register(&"other", _sandbox.scene("other.tscn", UnpreparedControl))
	_screens.register(&"recording", _sandbox.scene("recording.tscn", RecordingScreen))
	# The place's banner, no screen, prepared as one (feature 30).
	_screens.register(&"location_banner", _sandbox.scene("banner.tscn", PreparedBanner))
	_screens.prepare_all()
	var counts := await _advance_until_prepared()
	assert_array(PreparedScreen.prepared).is_equal([services, services, services])
	assert_array([UnpreparedControl.prepared, PreparedBanner.prepared]).is_equal([0, 1])
	var previous := 0
	for count in counts:
		assert_int(count - previous).is_less_equal(1)
		previous = count
	assert_array(_errors).is_empty()


func test_a_screen_has_the_registry_s_services_as_it_enters_the_tree_and_when_opened_again(
) -> void:
	var services := WgServices.new()
	_screens.services = services
	_screens.register(&"bag", _sandbox.scene("bag.tscn", RecordingScreen))
	var bag := _screens.open(&"bag") as RecordingScreen
	assert_object(bag.services_at_ready).is_same(services)
	bag.keep_on_close = true
	bag.close()
	bag.services = null
	_screens.reopen(bag)
	assert_object(bag.services).is_same(services)
	bag.keep_on_close = false
	bag.close()


func test_a_registry_made_alone_gives_no_services_and_keeps_none_alive() -> void:
	_screens.register(&"bag", _sandbox.scene("bag.tscn", RecordingScreen))
	var alone := _screens.open(&"bag") as RecordingScreen
	assert_object(alone.services).is_null()
	alone.close()
	var services := WgServices.new()
	var held: WeakRef = weakref(services)
	_screens.services = services
	services = null
	assert_object(held.get_ref()).is_null()
	assert_object(_screens.services).is_null()


## Waits, without advancing the registry, until the engine's thread has
## read every scene asked, for 30 seconds by the clock at most.
func _wait_for_the_reader() -> void:
	var reader := _screens.get(&"_reader") as Thread
	var deadline := Time.get_ticks_msec() + 30_000
	while reader != null and reader.is_alive() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func test_a_screen_opened_before_its_scene_is_read_waits_for_it_once() -> void:
	_screens.register(&"bag", _sandbox.scene("bag.tscn", RecordingScreen))
	_screens.prepare_all()
	var bag := _screens.open(&"bag", {"pocket": &"items"})
	assert_object(bag).is_instanceof(RecordingScreen)
	assert_dict(_screens.get(&"_requested") as Dictionary).is_empty()


func test_a_screen_opened_before_the_engine_gives_its_scene_is_kept_and_prepared_once() -> void:
	var path := _sandbox.scene("bag.tscn", PreparedScreen)
	_screens.register(&"bag", path)
	_screens.prepare_all()
	# Read by the engine's thread, not taken yet.
	await _wait_for_the_reader()
	_screens.open(&"bag").close()
	await _advance_until_prepared()
	_screens.advance()
	assert_array(PreparedScreen.prepared).has_size(1)
	assert_array(_screens.get(&"_to_prepare") as Array).is_empty()


func test_stopping_prepares_no_screen_left_to_prepare() -> void:
	for index in 3:
		_screens.register(
			StringName("p%d" % index), _sandbox.scene("p%d.tscn" % index, PreparedScreen)
		)
	_screens.prepare_all()
	await _wait_for_the_reader()
	# The three kept, one prepared.
	_screens.advance()
	_screens.stop()
	_screens.advance()
	assert_array(PreparedScreen.prepared).has_size(1)
	assert_bool(_screens.is_prepared()).is_true()


func test_stopping_waits_for_the_scene_being_read_reads_no_other_and_prepares_none() -> void:
	var paths: Array[String] = []
	# Too many for the engine's thread to read before it is stopped.
	for index in 40:
		paths.append(_sandbox.scene("s%d.tscn" % index, PreparedScreen))
		_screens.register(StringName("s%d" % index), paths[-1])
	_screens.prepare_all()
	_screens.stop()
	# The engine's thread is over: nothing is read as the game ends.
	assert_object(_screens.get(&"_reader")).is_null()
	(
		assert_int(
			paths.filter(func(path: String) -> bool: return ResourceLoader.has_cached(path)).size()
		)
		. is_less(paths.size())
	)
	_screens.advance()
	assert_bool(_screens.is_prepared()).is_true()
	assert_array(PreparedScreen.prepared).is_empty()


## Godot's threads, compiling a screen's scripts, can leave their load
## records behind, leaked as the game ends: the scenes go by the engine's
## thread instead.
func test_no_scene_is_asked_of_godots_threads() -> void:
	var paths: Array[String] = []
	for index in 4:
		paths.append(_sandbox.scene("q%d.tscn" % index, PreparedScreen))
		_screens.register(StringName("q%d" % index), paths[-1])
	_screens.prepare_all()
	var asked := func() -> Array:
		return paths.filter(
			func(path: String) -> bool:
				return (
					ResourceLoader.load_threaded_get_status(path)
					!= ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
				)
		)
	assert_array(asked.call()).is_empty()
	await _advance_until_prepared()
	assert_array(asked.call()).is_empty()
	assert_array((_screens.get(&"_kept") as Dictionary).keys()).contains_exactly_in_any_order(paths)


## A scene asked of Godot's threads and taken back at once leaves no trace a
## test can see, yet can leak its load record: the registry never asks.
func test_the_registry_never_asks_godots_threads_for_a_scene() -> void:
	var source := FileAccess.get_file_as_string((_screens.get_script() as Script).resource_path)
	assert_str(source).is_not_empty()
	assert_str(source).not_contains("load_threaded_request")


func test_a_screen_known_as_the_engines_thread_ends_is_read_too() -> void:
	_screens.register(&"first", _sandbox.scene("first.tscn", PreparedScreen))
	_screens.prepare_all()
	# Its thread over, not yet seen over by the registry.
	await _wait_for_the_reader()
	var later := _sandbox.scene("later.tscn", PreparedScreen)
	_screens.register(&"later", later)
	_screens.prepare_all()
	await _advance_until_prepared()
	assert_bool(_screens.is_prepared()).is_true()
	assert_bool((_screens.get(&"_kept") as Dictionary).has(later)).is_true()
	assert_array(PreparedScreen.prepared).has_size(2)


func test_a_screen_kept_on_close_hides_and_stops_then_opens_again_on_top() -> void:
	_screens.register(&"bag", _sandbox.scene("bag.tscn", RecordingScreen))
	_screens.register(&"party", _sandbox.scene("party.tscn", RecordingScreen))
	var kept := _screens.open(&"bag", {"first": true}) as RecordingScreen
	kept.keep_on_close = true
	var events: Array[String] = []
	_screens.screen_opened.connect(
		func(screen_name: StringName, _screen: WgScreen) -> void:
			events.append("opened %s" % screen_name)
	)
	_screens.screen_closed.connect(
		func(screen_name: StringName) -> void: events.append("closed %s" % screen_name)
	)
	kept.close()
	await get_tree().process_frame
	(
		assert_array(
			[
				is_instance_valid(kept),
				kept.is_inside_tree(),
				kept.visible,
				kept.process_mode,
				kept.close_calls
			]
		)
		. is_equal([true, true, false, Node.PROCESS_MODE_DISABLED, 1])
	)
	assert_array(_screens.stack()).is_empty()
	var party := _screens.open(&"party")
	assert_object(_screens.reopen(kept, {"again": true})).is_same(kept)
	assert_array([kept.is_closed(), kept.visible, kept.process_mode, kept.opened_with]).is_equal(
		[false, true, Node.PROCESS_MODE_INHERIT, {"again": true}]
	)
	# On top of the others: it draws last and takes the input.
	assert_array(_screens.stack()).is_equal([party, kept])
	assert_int(kept.get_index()).is_equal(_layer.get_child_count() - 1)
	assert_bool(_screens.handle_input(InputEventKey.new())).is_true()
	assert_array(kept.inputs).has_size(1)
	assert_array(events).is_equal(["closed bag", "opened party", "opened bag"])
	# Only a screen kept and closed opens again.
	assert_object(_screens.reopen(kept)).is_null()
	assert_object(_screens.reopen(party)).is_null()
	kept.keep_on_close = false
	kept.close()
