extends GdUnitTestSuite

const Log := preload("res://addons/wildgrass/core/log/log.gd")
const ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")
const SelfClosingScreen := preload("res://tests/support/self_closing_screen.gd")
const TICK := 1.0 / 60.0

var _sandbox: Sandbox
var _layer: Node
var _screens: ScreenRegistry
var _picture: ImageTexture
var _taken: Array[InputEvent]


func before_test() -> void:
	_sandbox = Sandbox.new()
	_layer = auto_free(Node.new())
	add_child(_layer)
	var logger := Log.new()
	logger.echo = false
	_screens = ScreenRegistry.new(logger, _layer)
	_picture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	_screens.capture = func() -> Texture2D: return _picture
	_taken = []
	_screens.input_taken.connect(func(event: InputEvent) -> void: _taken.append(event))


func after_test() -> void:
	_screens.stop()
	_sandbox.cleanup()


## A screen of `script` whose crossfade lasts `ticks`, and `back` ticks for
## those opened over it (below 0: theirs).
func _register(
	screen_name: StringName, ticks: int, back := -1, script: Script = RecordingScreen
) -> void:
	var node := Control.new()
	node.set_script(script)
	node.set(&"crossfade", ticks * TICK)
	node.set(&"crossfade_back", back * TICK if back >= 0 else -1.0)
	var packed := PackedScene.new()
	packed.pack(node)
	node.free()
	var path := _sandbox.root + "%s.tscn" % screen_name
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	ResourceSaver.save(packed, path)
	_screens.register(screen_name, path)


func _still() -> TextureRect:
	return _layer.get_child(-1, true) as TextureRect


func _ticks(count: int) -> void:
	for _tick in count:
		_screens.advance(TICK)


## A frame on: what comes next comes before the frame moves the crossfade,
## as a key does.
func _next_frame() -> void:
	await get_tree().process_frame


func test_a_screen_shows_over_the_picture_before_it_a_tick_at_a_time() -> void:
	_register(&"bag", 4)
	var opened: Array[StringName] = []
	_screens.screen_opened.connect(
		func(screen_name: StringName, _screen: WgScreen) -> void: opened.append(screen_name)
	)
	var bag := _screens.open(&"bag") as RecordingScreen
	# Opened and announced at once; the picture before it over it, whole.
	assert_array(opened).is_equal([&"bag"])
	assert_bool(_screens.is_crossfading()).is_true()
	assert_object(_still().texture).is_same(_picture)
	assert_array([_still().visible, _still().modulate.a]).is_equal([true, 1.0])
	var alphas: Array[float] = []
	for _tick in 4:
		_screens.advance(TICK)
		alphas.append(_still().modulate.a)
	assert_array(alphas).is_equal([0.75, 0.5, 0.25, 0.0])
	assert_bool(_screens.is_crossfading()).is_false()
	assert_bool(_still().visible).is_false()
	assert_object(_still().texture).is_null()
	assert_bool(_screens.handle_input(InputEventKey.new())).is_true()
	assert_array(bag.inputs).has_size(1)


func test_nothing_reaches_the_screens_while_a_crossfade_runs() -> void:
	_register(&"bag", 2)
	var bag := _screens.open(&"bag") as RecordingScreen
	# Every key taken, by none, without a sound; no mouse over the screen.
	assert_bool(_screens.handle_input(InputEventKey.new())).is_true()
	assert_bool(_screens.took_input()).is_true()
	assert_array(bag.inputs).is_empty()
	assert_array(_taken).is_empty()
	assert_int(bag.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_DISABLED)
	assert_int(bag.focus_behavior_recursive).is_equal(Control.FOCUS_BEHAVIOR_DISABLED)
	assert_int(_still().mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	_ticks(2)
	assert_int(bag.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	assert_int(bag.focus_behavior_recursive).is_equal(Control.FOCUS_BEHAVIOR_INHERITED)
	_screens.handle_input(InputEventKey.new())
	assert_array(_taken).has_size(1)


func test_a_screen_closing_goes_through_its_crossfade_then_closes() -> void:
	_register(&"bag", 4)
	var bag := _screens.open(&"bag") as RecordingScreen
	_ticks(4)
	await _next_frame()
	var closed: Array[String] = []
	bag.closed.connect(func() -> void: closed.append("bag"))
	bag.close()
	bag.close()
	# Hidden behind its own picture, still open: the player waits.
	assert_bool(bag.visible).is_false()
	assert_object(_still().texture).is_same(_picture)
	assert_array([bag.is_closed(), closed, _screens.top() == bag]).is_equal([false, [], true])
	assert_bool(_screens.handle_input(InputEventKey.new())).is_true()
	assert_array(bag.inputs).is_empty()
	_ticks(3)
	assert_array([bag.is_closed(), _still().modulate.a]).is_equal([false, 0.25])
	_ticks(1)
	assert_array([bag.is_closed(), closed, bag.close_calls]).is_equal([true, ["bag"], 1])
	assert_array(_screens.stack()).is_empty()
	assert_bool(_screens.is_crossfading()).is_false()


func test_the_screen_beneath_says_how_long_one_takes_back_to_it() -> void:
	_register(&"menu", 0, 2)
	_register(&"bag", 4)
	var menu := _screens.open(&"menu")
	var bag := _screens.open(&"bag")
	_ticks(4)
	await _next_frame()
	bag.close()
	_ticks(1)
	assert_bool(bag.is_closed()).is_false()
	_ticks(1)
	assert_bool(bag.is_closed()).is_true()
	assert_object(_screens.top()).is_same(menu)
	assert_int(menu.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)


func test_a_screen_over_one_hidden_for_it_shows_at_once() -> void:
	_register(&"menu", 0, 2)
	_register(&"bag", 4)
	var menu := _screens.open(&"menu")
	menu.hide()
	_screens.open(&"bag")
	assert_bool(_screens.is_crossfading()).is_false()
	# Over one shown, it fades in.
	menu.show()
	_screens.top().close()
	_ticks(2)
	_screens.open(&"bag")
	assert_bool(_screens.is_crossfading()).is_true()


func test_without_a_crossfade_a_screen_opens_and_closes_at_once() -> void:
	_register(&"menu", 0, 2)
	_register(&"bag", 0)
	_screens.open(&"menu")
	var bag := _screens.open(&"bag")
	assert_bool(_screens.is_crossfading()).is_false()
	# The one beneath times a crossfade, it gives none.
	bag.close()
	assert_bool(bag.is_closed()).is_true()
	assert_int(_layer.get_child_count(true)).is_equal(_layer.get_child_count())


func test_a_screen_closing_on_open_hidden_or_under_another_closes_at_once() -> void:
	_register(&"empty", 4, -1, SelfClosingScreen)
	_register(&"bag", 4)
	_register(&"party", 4)
	assert_bool(_screens.open(&"empty").is_closed()).is_true()
	assert_bool(_screens.is_crossfading()).is_false()
	var bag := _screens.open(&"bag")
	var party := _screens.open(&"party")
	_ticks(4)
	bag.close()
	assert_bool(bag.is_closed()).is_true()
	party.hide()
	party.close()
	assert_bool(party.is_closed()).is_true()
	assert_bool(_screens.is_crossfading()).is_false()


func test_a_screen_freed_while_it_goes_ends_the_crossfade() -> void:
	_register(&"bag", 4)
	var bag := _screens.open(&"bag") as RecordingScreen
	_ticks(4)
	bag.close()
	var closed: Array[StringName] = []
	_screens.screen_closed.connect(
		func(screen_name: StringName) -> void: closed.append(screen_name)
	)
	bag.free()
	assert_array(closed).is_equal([&"bag"])
	assert_bool(_screens.is_crossfading()).is_false()
	assert_bool(_still().visible).is_false()


func test_a_crossfade_starting_ends_the_one_under_way() -> void:
	_register(&"bag", 4)
	_register(&"party", 2)
	_screens.open(&"bag")
	_ticks(1)
	await _next_frame()
	# Over the bag shown: the party's crossfade from the start.
	_screens.open(&"party")
	assert_float(_still().modulate.a).is_equal(1.0)
	_ticks(2)
	assert_bool(_screens.is_crossfading()).is_false()


func test_a_screen_opened_while_one_goes_shows_at_once_beneath_its_picture() -> void:
	_register(&"bag", 4)
	_register(&"party", 2)
	var bag := _screens.open(&"bag")
	_ticks(4)
	await _next_frame()
	bag.close()
	_ticks(1)
	var party := _screens.open(&"party")
	assert_float(_still().modulate.a).is_equal(0.75)
	_ticks(3)
	assert_bool(bag.is_closed()).is_true()
	assert_object(_screens.top()).is_same(party)
	assert_bool(_screens.is_crossfading()).is_false()


func test_a_crossfade_lasts_its_whole_ticks_a_frame_a_hair_short_still_one() -> void:
	_register(&"bag", 16)
	_screens.open(&"bag")
	for _frame in 15:
		_screens.advance(1.0 / 60.0 - 1e-9)
	assert_bool(_screens.is_crossfading()).is_true()
	_screens.advance(1.0 / 60.0 - 1e-9)
	assert_bool(_screens.is_crossfading()).is_false()


func test_a_screen_opened_during_a_crossfade_stays_beneath_the_picture() -> void:
	_register(&"bag", 4)
	_register(&"box", 0)
	_screens.open(&"bag")
	var box := _screens.open(&"box")
	assert_bool(_screens.is_crossfading()).is_true()
	assert_int(_still().get_index(true)).is_greater(box.get_index(true))
	assert_bool(_layer.get_children().has(_still())).is_false()


func test_with_no_picture_to_read_a_crossfade_still_takes_its_time() -> void:
	_screens.capture = Callable()
	_register(&"bag", 2)
	var bag := _screens.open(&"bag")
	_ticks(2)
	bag.close()
	assert_object(_still().texture).is_null()
	assert_bool(bag.is_closed()).is_false()
	_ticks(2)
	assert_bool(bag.is_closed()).is_true()


func test_a_crossfade_started_once_its_frame_has_moved_takes_its_first_step_at_once() -> void:
	_register(&"bag", 4)
	_register(&"one", 1)
	_screens.advance(TICK)
	var bag := _screens.open(&"bag")
	# Its first frame shows a quarter of the bag, as the reference's first
	# after its freeze.
	assert_float(_still().modulate.a).is_equal(0.75)
	_ticks(3)
	await _next_frame()
	bag.close()
	assert_float(_still().modulate.a).is_equal(1.0)
	_ticks(4)
	_screens.open(&"one")
	assert_bool(_screens.is_crossfading()).is_false()
	# One tick long, gone already: the screen whole, and reached.
	assert_int(_screens.top().mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	_screens.top().close()
	assert_bool(_screens.stack().is_empty()).is_true()


func test_a_screen_closing_while_one_goes_ends_that_one_first() -> void:
	_register(&"bag", 4)
	_register(&"party", 2)
	var bag := _screens.open(&"bag")
	_ticks(4)
	await _next_frame()
	bag.close()
	var party := _screens.open(&"party")
	await _next_frame()
	party.close()
	# The bag gone at once, the party going through its own.
	assert_array([bag.is_closed(), party.is_closed()]).is_equal([true, false])
	_ticks(2)
	assert_bool(party.is_closed()).is_true()
	assert_array(_screens.stack()).is_empty()
