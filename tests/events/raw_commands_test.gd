extends GdUnitTestSuite

# Commands with no class of the engine's, done by the game (feature 21):
# `add_command()` gives what a code does, wherever its list runs.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

const CODE := 999

var _world: World
## Each call: the parameters given.
var _calls: Array[Array] = []


## A game's object doing a command, which may be freed as it waits.
class Doer:
	extends Node

	signal let_go

	func wait_for_it(_running: _Run, _parameters: Array) -> void:
		await let_go


func before_test() -> void:
	_calls = []
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_world.maps.traveller = _world.walker(Vector2i(5, 5), WgPlayerInput.new())


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


static func _raw(parameters := [], about := "") -> WgEventRaw:
	var made := WgEventRaw.new()
	made.code = CODE
	made.parameters = parameters
	made.about = about
	return made


## An event running `commands` by itself, `trigger` its page's.
func _event(commands: Array, trigger := WgEventPage.Trigger.AUTORUN) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(2, 2))
	var typed: Array[WgEventCommand] = []
	typed.assign(commands)
	event.pages = [
		Events.page(typed, {"trigger": trigger}), Events.page([], {"condition": "switch_1"})
	]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func _advance(frames := 3) -> void:
	for _frame in frames:
		_world.events.advance(1.0 / 60.0)


func _flag(number := 1) -> bool:
	return _world.story.has(StringName("switch_%d" % number))


func _told() -> int:
	return (
		_world
		. logged
		. filter(func(line: String) -> bool: return line.contains("not handled yet"))
		. size()
	)


func _note(running: _Run, parameters: Array) -> void:
	_calls.append(parameters)
	running.story.set_flag(&"switch_2")


func _spoil(_running: _Run, parameters: Array) -> void:
	parameters[0]["name"] = "changed"
	parameters.clear()


func test_the_game_does_a_command_with_no_class_given_its_list_and_parameters() -> void:
	_world.events.add_command(CODE, _spoil)
	_world.events.add_command(CODE, _note)
	_event([_raw([1, {"name": "bell"}]), Events.switch_on()])
	_advance()
	assert_array(_calls).is_equal([[1, {"name": "bell"}]])
	assert_bool(_flag(2)).is_true()
	assert_bool(_flag()).is_true()
	assert_int(_told()).is_equal(0)


func test_what_the_game_does_never_changes_the_command() -> void:
	_world.events.add_command(CODE, _spoil)
	var raw := _raw([{"name": "bell"}])
	_event([raw, Events.switch_on()])
	_advance()
	assert_bool(_flag()).is_true()
	assert_array(raw.parameters).is_equal([{"name": "bell"}])


func test_the_list_waits_until_the_game_s_command_ends() -> void:
	var doer: Doer = auto_free(Doer.new())
	_world.events.add_command(CODE, doer.wait_for_it)
	_event([_raw(), Events.switch_on()])
	_advance(10)
	assert_bool(_flag()).is_false()
	doer.let_go.emit()
	_advance()
	assert_bool(_flag()).is_true()


func test_a_common_event_s_command_is_the_game_s_too_its_caller_waiting() -> void:
	var doer: Doer = auto_free(Doer.new())
	_world.events.add_command(CODE, doer.wait_for_it)
	var common := WgCommonEvent.new()
	common.commands = [_raw(), Events.switch_on(3)] as Array[WgEventCommand]
	_world.events.commons._commons[4] = common
	var call_common := WgEventCallCommon.new()
	call_common.common_event = 4
	_event([call_common, Events.switch_on()])
	_advance(10)
	assert_array([_flag(3), _flag()]).is_equal([false, false])
	doer.let_go.emit()
	_advance()
	assert_array([_flag(3), _flag()]).is_equal([true, true])


func test_a_list_stopped_as_the_game_s_command_waits_never_goes_on() -> void:
	var doer: Doer = auto_free(Doer.new())
	_world.events.add_command(CODE, doer.wait_for_it)
	var event := _event([_raw(), Events.switch_on()])
	_advance()
	_world.events.stop_all()
	event.free()
	doer.let_go.emit()
	_advance()
	assert_bool(_flag()).is_false()


func test_a_parallel_list_whose_map_is_left_as_the_game_s_command_waits_never_goes_on() -> void:
	var doer: Doer = auto_free(Doer.new())
	_world.events.add_command(CODE, doer.wait_for_it)
	var event := _event([_raw(), Events.switch_on()], WgEventPage.Trigger.PARALLEL)
	_advance()
	event.free()
	_world.maps.cleared.emit()
	doer.let_go.emit()
	_advance()
	assert_bool(_flag()).is_false()


func test_a_game_s_object_freed_no_longer_holds_the_list_then_its_command_is_told() -> void:
	var doer := Doer.new()
	_world.events.add_command(CODE, doer.wait_for_it)
	_event([_raw(), _raw(), Events.switch_on()])
	_advance()
	assert_int(_told()).is_equal(0)
	doer.free()
	_advance()
	assert_bool(_flag()).is_true()
	assert_int(_told()).is_equal(1)


func test_a_script_to_write_is_never_the_game_s_command() -> void:
	_world.events.add_command(CODE, _note)
	_event([_raw([], "a script to write: x"), Events.switch_on()])
	_advance()
	assert_array(_calls).is_empty()
	assert_bool(_flag()).is_true()
	assert_int(_told()).is_equal(1)
