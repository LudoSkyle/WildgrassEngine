extends GdUnitTestSuite

# A branch's script condition that waits (feature 22): the list holds until
# it answers, the condition run once, as the reference's interpreter waits
# for a condition opening a screen; anywhere else a condition answers at
# once.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

## `asked()`: counts its calls in variable 7, waits until switch 8 is on,
## then answers switch 1; switch 8 already on, it answers at once.
const WORDS := (
	"extends WgScriptContext\n\n"
	+ "func asked() -> bool:\n"
	+ '\tset_value(&"variable_7", int(value(&"variable_7")) + 1)\n'
	+ '\twhile not flag(&"switch_8"):\n'
	+ "\t\tawait (Engine.get_main_loop() as SceneTree).process_frame\n"
	+ '\treturn flag(&"switch_1")\n'
)

var _world: World
var _player: WgWalker
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 6), WgPlayerInput.new())
	_world.maps.traveller = _player
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	_world.sandbox.set_setting(WgScriptContext.SETTING, _world.sandbox.write("words.gd", WORDS))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Event `number` on `cell`, its one page running `commands` by `trigger`.
func _event(
	cell: Vector2i, commands: Array[WgEventCommand], trigger: WgEventPage.Trigger, number := 1
) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	var page := Events.page(commands, {"trigger": trigger})
	page.sheet = _sheet
	event.pages = [page] as Array[WgEventPage]
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func _asked(source := "await asked()", negate := false) -> WgEventIf:
	var made := WgEventIf.new()
	made.kind = WgEventIf.Kind.SCRIPT
	made.source = source
	made.negate = negate
	return made


## A branch on `condition`: switch 2 if it holds, else switch 3; then switch 4.
func _branch(condition: WgEventIf) -> Array[WgEventCommand]:
	return [
		condition,
		Events.at(Events.switch_on(2), 1),
		Events.at(WgEventBlockEnd.new(), 1),
		WgEventElse.new(),
		Events.at(Events.switch_on(3), 1),
		Events.at(WgEventBlockEnd.new(), 1),
		WgEventBlockEnd.new(),
		Events.switch_on(4),
	]


## Advances the events `frames` frames, a real frame each.
func _run(frames := 5) -> void:
	for _frame in frames:
		_world.events.advance(1.0 / 60.0)
		await get_tree().process_frame


## Answers the condition waiting: `yes`.
func _answer(yes: bool) -> void:
	if yes:
		_world.story.set_flag(&"switch_1")
	else:
		_world.story.clear_flag(&"switch_1")
	_world.story.set_flag(&"switch_8")


func _taken() -> Array:
	return [2, 3, 4].map(func(number: int) -> bool: return _world.story.has(&"switch_%d" % number))


func _asked_times() -> int:
	return int(_world.story.value(&"variable_7"))


func _logged(text: String) -> Array:
	return _world.logged.filter(func(line: String) -> bool: return line.contains(text))


func test_a_branch_waits_for_its_script_condition_asked_once_then_branches() -> void:
	var event := _event(Vector2i(2, 2), _branch(_asked()), WgEventPage.Trigger.ACTION)
	_world.events.start(event)
	await _run()
	assert_array(_taken()).is_equal([false, false, false])
	assert_bool(_world.events.main.waiting).is_true()
	_answer(true)
	await _run()
	assert_array(_taken()).is_equal([true, false, true])
	assert_int(_asked_times()).is_equal(1)
	assert_bool(_world.events.main.is_running()).is_false()
	assert_array(_logged("not true or false")).is_empty()


func test_turned_over_a_condition_that_waits_takes_the_other_way() -> void:
	var event := _event(
		Vector2i(2, 2), _branch(_asked("await asked()", true)), WgEventPage.Trigger.ACTION
	)
	_world.events.start(event)
	await _run()
	_answer(true)
	await _run()
	assert_array(_taken()).is_equal([false, true, true])
	assert_int(_asked_times()).is_equal(1)


func test_a_condition_answering_at_once_branches_at_once() -> void:
	# Answering false, turned over: it holds.
	_answer(false)
	var event := _event(
		Vector2i(2, 2), _branch(_asked("await asked()", true)), WgEventPage.Trigger.ACTION
	)
	_world.events.start(event)
	_world.events.advance(1.0 / 60.0)
	assert_array(_taken()).is_equal([true, false, true])
	assert_int(_asked_times()).is_equal(1)


func test_a_branch_s_condition_that_does_not_compile_is_false_turned_over_true() -> void:
	var event := _event(Vector2i(2, 2), _branch(_asked("((", true)), WgEventPage.Trigger.ACTION)
	_world.events.start(event)
	await (
		assert_error(func() -> void: _world.events.advance(1.0 / 60.0))
		. is_runtime_error("Parse Error: Expected grouping expression.")
	)
	assert_array(_taken()).is_equal([true, false, true])


func test_in_a_parallel_list_the_list_waits_the_others_go_on() -> void:
	_event(Vector2i(2, 2), _branch(_asked()), WgEventPage.Trigger.PARALLEL, 1)
	var counting: Array[WgEventCommand] = [Events.variable(9, WgEventSetVariables.Operation.ADD, 1)]
	_event(Vector2i(4, 2), counting, WgEventPage.Trigger.PARALLEL, 2)
	await _run(6)
	assert_array(_taken()).is_equal([false, false, false])
	assert_int(_asked_times()).is_equal(1)
	assert_int(int(_world.story.value(&"variable_9"))).is_equal(6)
	assert_bool(_world.events.main.is_running()).is_false()
	# Answered on the next frame, the list going on at the one after.
	_answer(true)
	await _run(2)
	assert_array(_taken()).is_equal([true, false, true])


func test_its_event_erased_or_its_map_left_while_it_waits_nothing_branches() -> void:
	var erased := _event(Vector2i(2, 2), _branch(_asked()), WgEventPage.Trigger.PARALLEL, 1)
	await _run()
	_world.events.erase(erased)
	_answer(true)
	await _run()
	assert_array(_taken()).is_equal([false, false, false])
	assert_int(_asked_times()).is_equal(1)
	_world.story.clear_flag(&"switch_8")
	_event(Vector2i(4, 2), _branch(_asked()), WgEventPage.Trigger.PARALLEL, 2)
	await _run()
	assert_int(_asked_times()).is_equal(2)
	_world.maps.clear()
	_answer(true)
	await _run()
	assert_array(_taken()).is_equal([false, false, false])
	# Out of the tree once the maps are gone.
	_player.free()


func test_a_game_loaded_while_it_waits_nothing_branches() -> void:
	var event := _event(Vector2i(2, 2), _branch(_asked()), WgEventPage.Trigger.ACTION)
	_world.events.start(event)
	await _run()
	var stopped := _world.events.main
	_world.events.stop_all()
	_answer(true)
	await _run()
	assert_array(_taken()).is_equal([false, false, false])
	# The list stopped stays where it was.
	assert_int(stopped.index).is_equal(0)


func test_a_list_set_up_again_while_it_waits_runs_its_new_list_whole() -> void:
	var run := _Run.new(_world.events)
	run.setup(_branch(_asked()), null)
	run.advance(1.0 / 60.0)
	assert_bool(run.waiting).is_true()
	run.setup([Events.switch_on(5), Events.switch_on(6)] as Array[WgEventCommand], null)
	_answer(true)
	await _run(2)
	run.advance(1.0 / 60.0)
	assert_array(_taken()).is_equal([false, false, false])
	assert_bool(_world.story.has(&"switch_5") and _world.story.has(&"switch_6")).is_true()


func test_a_condition_that_waits_anywhere_else_is_false_at_once_logged() -> void:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], null)
	assert_bool(_asked().holds(run)).is_false()
	assert_array(_logged("a script condition answers Object, not true or false at once")).has_size(
		1
	)
	var both := WgEventIf.new()
	both.kind = WgEventIf.Kind.ALL
	both.terms = [_asked("true"), _asked()] as Array[WgEventCommand]
	var event := _event(Vector2i(2, 2), _branch(both), WgEventPage.Trigger.ACTION)
	_world.events.start(event)
	_world.events.advance(1.0 / 60.0)
	assert_array(_taken()).is_equal([false, true, true])
	assert_array(_logged("not true or false at once")).has_size(2)
	assert_int(_asked_times()).is_equal(2)
	# The conditions still waiting end.
	_answer(false)
	await _run(2)
