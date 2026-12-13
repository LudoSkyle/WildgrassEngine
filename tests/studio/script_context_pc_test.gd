extends GdUnitTestSuite

# Studio's words for events' scripts (feature 22), on the PC (feature 37):
# `start_pc` opens the box screen.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const BoxesWorld := preload("res://tests/support/boxes_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_start_pc_opens_the_box_screen_and_the_list_waits_until_it_closes() -> void:
	var ended := []
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	var running := func() -> void:
		await run.run_script("await start_pc()")
		ended.append(true)
	running.call()
	await get_tree().process_frame
	var screen := _world.screens.top() as WgBoxesScreen
	assert_object(screen).is_not_null()
	assert_array(ended).is_empty()
	_world.press("ui_cancel")
	for _frame in 3:
		await get_tree().process_frame
	# Closed, then freed.
	assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()
	assert_array(ended).is_equal([true])


func test_the_storage_system_opens_the_box_screen_without_its_start_sound() -> void:
	var sounds := BoxesWorld.Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	_world.services.audio = sounds
	var ended := []
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	var running := func() -> void:
		await run.run_script("await open_pokemon_storage_system()")
		ended.append(true)
	running.call()
	await get_tree().process_frame
	var screen := _world.screens.top() as WgBoxesScreen
	assert_object(screen).is_not_null()
	assert_array(ended).is_empty()
	assert_array(sounds.played).is_empty()
	_world.press("ui_cancel")
	for _frame in 3:
		await get_tree().process_frame
	assert_array(ended).is_equal([true])
	assert_array(sounds.played).is_equal([&"pc_off"])
