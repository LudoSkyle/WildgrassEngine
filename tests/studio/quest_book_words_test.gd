extends GdUnitTestSuite

# Studio's word for events' scripts opening the quest book (feature 7):
# `quest_book`, and its other names.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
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


func test_quest_book_opens_the_book_the_list_waiting_until_it_closes_then_two_frames() -> void:
	for word: String in ["quest_book", "livre_quetes", "quest_ui"]:
		var ended := []
		var run := _start("await %s()" % word, ended)
		await get_tree().process_frame
		var screen := _world.screens.top() as WgQuestBookScreen
		assert_object(screen).is_not_null()
		assert_array(ended).is_empty()
		_world.press("ui_cancel")
		for _frame in 3:
			await get_tree().process_frame
		assert_bool(not is_instance_valid(screen) or screen.is_closed()).is_true()
		assert_array(ended).is_equal([true])
		assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)
