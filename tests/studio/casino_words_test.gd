extends GdUnitTestSuite

# Studio's word for the casino, `casino(kind, speed)`: nothing without a
# coin; the slot machine or Voltorb Flip on the coin case, then two frames;
# another kind nothing.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)


func after_test() -> void:
	StudioWords.remove()
	_world.root.free()
	_world.cleanup()


func _start(source: String, ended: Array) -> _Run:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], _world.event_at(Vector2i(5, 5), 3))
	var running := func() -> void:
		await run.run_script(source)
		ended.append(true)
	running.call()
	return run


func _frames(count := 2) -> void:
	for each in count:
		await get_tree().process_frame


func test_the_slot_machine_opens_on_the_coin_case_at_its_speed_then_two_frames() -> void:
	_world.story.set_value(&"variable_41", 30)
	var ended := []
	var run := _start('await casino(&"slotmachine", 3)', ended)
	await _frames()
	var screen := _world.screens.top() as WgSlotMachineScreen
	assert_object(screen).is_not_null()
	assert_int(screen.speed).is_equal(3)
	assert_str(str(screen.coins_value)).is_equal("variable_41")
	assert_int(screen.coins_shown).is_equal(30)
	assert_array(ended).is_empty()
	screen.close()
	await _frames()
	assert_array(ended).is_equal([true])
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)


func test_without_a_coin_nothing_opens_nor_waits() -> void:
	var ended := []
	var run := _start('await casino(&"slotmachine")', ended)
	await _frames()
	assert_array(ended).is_equal([true])
	assert_object(_world.screens.top()).is_null()
	assert_float(run.wait_left).is_equal(0.0)


func test_the_slot_machine_s_speed_is_2_by_default() -> void:
	_world.story.set_value(&"variable_41", 30)
	_start('await casino(&"slotmachine")', [])
	await _frames()
	assert_int((_world.screens.top() as WgSlotMachineScreen).speed).is_equal(2)


func test_voltorb_flip_by_default_opens_on_the_coin_case_another_kind_does_nothing() -> void:
	_world.story.set_value(&"variable_41", 30)
	var ended := []
	var run := _start("await casino()", ended)
	await _frames()
	var screen := _world.screens.stack()[0] as WgVoltorbFlipScreen
	assert_object(screen).is_not_null()
	assert_str(str(screen.coins_value)).is_equal("variable_41")
	assert_int(screen.coins_shown).is_equal(30)
	assert_array(ended).is_empty()
	screen.close()
	await _frames()
	assert_array(ended).is_equal([true])
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)
	assert_array(_world.logged_lines("Voltorb Flip")).is_empty()
	ended.clear()
	run = _start('await casino(&"roulette")', ended)
	await _frames()
	assert_array(ended).is_equal([true])
	assert_float(run.wait_left).is_equal(0.0)
