extends GdUnitTestSuite

# Event scripts (feature 22): GDScript a list, a condition or a route step
# runs in the project's script words. Events and lists built by the tests.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const Moves := preload("res://tests/events/moves_test.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World
var _player: WgWalker
var _sheet: Texture2D


func before_test() -> void:
	_world = World.new(self)
	_world.map({}, Vector2i(12, 12))
	_player = _world.walker(Vector2i(5, 6), WgPlayerInput.new())
	_world.maps.traveller = _player
	_sheet = ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _event(cell: Vector2i, pages: Array[WgEventPage], number := 1) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	for each in pages:
		each.sheet = _sheet
	event.pages = pages
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


## An event running `commands` by itself, once.
func _autorun(commands: Array[WgEventCommand]) -> WgEvent:
	var ended := WgEventSetLocalSwitch.new()
	ended.letter = "D"
	commands.append(ended)
	return _event(
		Vector2i(2, 2),
		[
			Events.page(commands, {"trigger": WgEventPage.Trigger.AUTORUN}),
			Events.page([], {"condition": "local:D"})
		]
	)


static func _script(source: String) -> WgEventScript:
	var made := WgEventScript.new()
	made.source = source
	return made


## Advances the game `frames` frames, a real frame each, the clock too.
func _run(frames := 10) -> void:
	for _frame in frames:
		_world.clock.advance(1.0 / 60.0)
		_world.events.advance(1.0 / 60.0)
		for walker in _world.walkers.all():
			walker.advance(1.0 / 60.0)
		await get_tree().process_frame


func _holds(source: String, event: WgEvent) -> bool:
	var condition := WgEventIf.new()
	condition.kind = WgEventIf.Kind.SCRIPT
	condition.source = source
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	return condition.holds(run)


func _logged(text: String) -> Array:
	return _world.logged.filter(func(line: String) -> bool: return line.contains(text))


func test_an_event_freed_by_a_list_before_its_turn_runs_nothing() -> void:
	var frees := WgEventScript.new()
	frees.source = "var other := character(2)\nif other != null:\n\tother.free()"
	_event(
		Vector2i(1, 1),
		(
			[
				Events.page(
					[frees] as Array[WgEventCommand], {"trigger": WgEventPage.Trigger.PARALLEL}
				)
			]
			as Array[WgEventPage]
		),
		1
	)
	_event(
		Vector2i(2, 1),
		(
			[
				Events.page(
					[Events.switch_on(9)] as Array[WgEventCommand],
					{"trigger": WgEventPage.Trigger.PARALLEL}
				)
			]
			as Array[WgEventPage]
		),
		2
	)
	_world.events.advance(1.0 / 60.0)
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_9")).is_false()


func test_a_map_s_scripts_are_compiled_together_on_the_frame_after_its_build() -> void:
	var said := WgEventScript.new()
	said.source = 'var shown = 4\nset_flag(&"switch_4")'
	var other := WgEventScript.new()
	other.source = 'var told = 5\nset_flag(&"switch_5")'
	var asked := WgEventIf.new()
	asked.kind = WgEventIf.Kind.SCRIPT
	asked.source = 'not flag(&"switch_7")'
	var again := WgEventScript.new()
	again.source = said.source
	var page := Events.page([said, other, asked, again] as Array[WgEventCommand])
	var event := _event(Vector2i(1, 1), [page] as Array[WgEventPage], 1)
	_world.events._on_map_built(_world.maps.current)
	var scripts := _world.events.scripts
	var keys: Array[String] = [
		scripts._key(said.source, false),
		scripts._key(other.source, false),
		scripts._key(asked.source, true)
	]
	assert_bool(scripts._compiled.has(keys[0])).is_false()
	_world.events.advance(1.0 / 60.0)
	# One class holds them all, untyped lines and all: the context read once;
	# a script met twice is in it once.
	assert_int(scripts._together.size()).is_equal(1)
	var held := scripts._together[0].get_script_constant_map().values()
	assert_int(held.size()).is_equal(3)
	for key in keys:
		assert_bool(held.has(scripts._compiled.get(key))).is_true()
	_world.events.start(event)
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_4") and _world.story.has(&"switch_5")).is_true()
	assert_bool(_holds(asked.source, event)).is_true()


func test_while_a_map_changes_its_scripts_wait_for_the_screen_covered() -> void:
	var said := _script('set_flag(&"switch_4")')
	var other := _script('set_flag(&"switch_5")')
	var page := Events.page([said, other] as Array[WgEventCommand])
	_event(Vector2i(1, 1), [page] as Array[WgEventPage], 1)
	_world.events._on_map_built(_world.maps.current)
	var scripts := _world.events.scripts
	var key := scripts._key(said.source, false)
	# The fade going out is played: nothing compiled in its frames.
	_world.maps.is_changing = true
	_world.events.advance(1.0 / 60.0)
	assert_bool(scripts._compiled.has(key)).is_false()
	_world.maps.covered.emit()
	assert_bool(scripts._compiled.has(key)).is_true()
	assert_int(scripts._together.size()).is_equal(1)
	_world.maps.is_changing = false


func test_a_script_compiled_before_its_map_is_not_compiled_again() -> void:
	var said := _script('set_flag(&"switch_4")')
	var other := _script('set_flag(&"switch_5")')
	var told := _script('set_flag(&"switch_6")')
	var scripts := _world.events.scripts
	scripts.prepare(said.source, false)
	var first := scripts._compiled[scripts._key(said.source, false)]
	var page := Events.page([said, other, told] as Array[WgEventCommand])
	_event(Vector2i(1, 1), [page] as Array[WgEventPage], 1)
	_world.events._on_map_built(_world.maps.current)
	_world.events.advance(1.0 / 60.0)
	assert_object(scripts._compiled[scripts._key(said.source, false)]).is_same(first)
	assert_int(scripts._together[0].get_script_constant_map().size()).is_equal(2)


func test_a_script_that_does_not_compile_leaves_the_others_compiled_by_halves() -> void:
	var said := WgEventScript.new()
	said.source = 'set_flag(&"switch_4")'
	var broken := WgEventScript.new()
	broken.source = "func broken(:"
	var page := Events.page([said, broken] as Array[WgEventCommand])
	# Its own way of moving's scripts too.
	var step := WgMoveStep.new()
	step.kind = WgMoveStep.Kind.CALL
	step.call = 'set_flag(&"switch_5")'
	page.move_route = WgMoveRoute.new()
	page.move_route.steps = [step]
	var event := _event(Vector2i(1, 1), [page] as Array[WgEventPage], 1)
	_world.events._on_map_built(_world.maps.current)
	var scripts := _world.events.scripts
	var advance := func() -> void: _world.events.advance(1.0 / 60.0)
	# All three together, then the lone first, then the other two, then each.
	for fails: bool in [true, false, true, true, false]:
		if fails:
			await assert_error(advance).is_runtime_error("Parse Error: Expected parameter name.")
		else:
			advance.call()
	assert_bool(scripts._compiled.has(scripts._key(said.source, false))).is_true()
	assert_bool(scripts._compiled.has(scripts._key(step.call, false))).is_true()
	assert_bool(_world.events._halves.is_empty()).is_true()
	# One that does not compile is told with its place when it runs, once,
	# not compiled again.
	_world.logged.clear()
	_world.events.start(event)
	for _frame in 3:
		advance.call()
	assert_bool(_world.story.has(&"switch_4")).is_true()
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("does not compile")
			)
		)
		. has_size(1)
	)


func test_a_script_with_a_string_over_several_lines_is_compiled_alone() -> void:
	var said := WgEventScript.new()
	said.source = 'set_value(&"variable_3", """a\nb""")'
	var other := WgEventScript.new()
	other.source = 'set_flag(&"switch_4")'
	var event := _event(
		Vector2i(1, 1),
		[Events.page([said, other] as Array[WgEventCommand])] as Array[WgEventPage],
		1
	)
	_world.events._on_map_built(_world.maps.current)
	_world.events.advance(1.0 / 60.0)
	var scripts := _world.events.scripts
	var alone: GDScript = scripts._compiled[scripts._key(said.source, false)]
	assert_bool(scripts._together[0].get_script_constant_map().values().has(alone)).is_false()
	_world.events.start(event)
	for _frame in 3:
		_world.events.advance(1.0 / 60.0)
	# Not indented again inside a class holding others.
	assert_str(str(_world.story.value(&"variable_3"))).not_contains("\t\t")
	assert_bool(_world.story.has(&"switch_4")).is_true()


func test_a_script_runs_its_lines_with_the_engine_s_words() -> void:
	_world.story.set_value(&"variable_2", 4)
	var event := _autorun(
		(
			[
				_script(
					(
						'set_flag(&"switch_1")\nset_value(&"variable_2", '
						+ 'value(&"variable_2") + 5)\nif this.event_id == 1 and '
						+ 'character(-1) == player:\n\tset_local("B")'
					)
				)
			]
			as Array[WgEventCommand]
		)
	)
	await _run(3)
	assert_bool(_world.story.has(&"switch_1")).is_true()
	assert_int(int(_world.story.value(&"variable_2"))).is_equal(9)
	assert_bool(_world.story.has(_world.story.local(event, &"B"))).is_true()


func test_a_script_finds_an_event_by_its_title_the_first_by_number_erased_or_not() -> void:
	var titled: Array[WgEvent] = []
	for number: int in [4, 3, 2]:
		titled.append(_event(Vector2i(number, 8), [Events.page()], number))
	titled[0].title = "§ Computer"
	titled[1].title = "§ Computer"
	titled[2].title = "Other"
	titled[1].erased = true
	_autorun(
		(
			[
				_script(
					(
						'set_value(&"variable_1", event_titled("§ Computer").event_id)\n'
						+ 'set_flag(&"switch_1", event_titled("Nobody") == null)'
					)
				)
			]
			as Array[WgEventCommand]
		)
	)
	await _run(3)
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(3)
	assert_bool(_world.story.has(&"switch_1")).is_true()
	# A common event's script looks on the map shown.
	var context := WgScriptContext.new()
	context.bind(_world.events, null, null, {})
	assert_object(context.event_titled("Other")).is_same(titled[2])
	# Outside the game, none.
	assert_object(WgScriptContext.new().event_titled("Other")).is_null()


func test_a_message_asked_for_after_a_script_is_said_once_it_ends_the_list_waiting() -> void:
	_autorun(
		(
			[
				_script(
					(
						'say_after("Hi, {who}!", {"values": {"who": "Ann"}, '
						+ '"speaker": ""})\nset_flag(&"switch_3")'
					)
				),
				Events.switch_on(4),
			]
			as Array[WgEventCommand]
		)
	)
	await _run(3)
	# The script went on; the message after it, the list waiting.
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	(
		assert_array(
			[
				_world.story.has(&"switch_3"),
				_world.dialogue.box.shown_text(),
				_world.story.has(&"switch_4")
			]
		)
		. is_equal([true, "Hi, Ann!", false])
	)
	var read := InputEventAction.new()
	read.action = "ui_accept"
	read.pressed = true
	_world.screens.handle_input(read)
	await _run(3)
	assert_bool(_world.story.has(&"switch_4")).is_true()


func test_what_a_script_asks_to_do_after_it_is_done_once_it_ends_in_turn_the_list_waiting() -> void:
	_autorun(
		(
			[
				_script(
					(
						# The first's own wait ended, the list still waits for the next.
						"var own := func() -> void:\n\t_run()._end_wait(_run()._start_wait())\n"
						+ "do_after(own)\n"
						+ 'do_after(wait.bind(0.3))\ndo_after(set_flag.bind(&"switch_5"))\n'
						+ 'set_flag(&"switch_3")'
					)
				),
				Events.switch_on(4),
			]
			as Array[WgEventCommand]
		)
	)
	await _run(6)
	assert_array([&"switch_3", &"switch_5", &"switch_4"].map(_world.story.has)).is_equal(
		[true, false, false]
	)
	await _run(30)
	assert_array([&"switch_3", &"switch_5", &"switch_4"].map(_world.story.has)).is_equal(
		[true, true, true]
	)


func test_a_list_set_up_again_forgets_what_its_last_script_asked_to_do_after() -> void:
	# Ended while its script waits, the list starts again; the first run
	# of the script, ending during the second, does nothing more.
	_autorun(
		(
			[
				_script(
					(
						'if not flag(&"switch_7"):\n\tset_flag(&"switch_7")\n'
						+ '\tdo_after(set_flag.bind(&"switch_5"))\n\tawait wait(0.3)\n'
						+ "else:\n\tawait wait(0.6)"
					)
				),
			]
			as Array[WgEventCommand]
		)
	)
	await _run(6)
	_world.events.main.finish()
	await _run(50)
	assert_bool(_world.story.has(&"switch_7")).is_true()
	assert_bool(_world.story.has(&"switch_5")).is_false()


func test_once_its_list_ended_what_a_script_asked_to_do_after_is_not_done() -> void:
	_autorun(
		(
			[
				_script('do_after(_run().finish)\ndo_after(set_flag.bind(&"switch_5"))'),
				Events.switch_on(4),
			]
			as Array[WgEventCommand]
		)
	)
	await _run(10)
	assert_array([&"switch_5", &"switch_4"].map(_world.story.has)).is_equal([false, false])


func test_the_list_waits_for_its_script_and_its_scripts_share_their_memory() -> void:
	_autorun(
		(
			[
				_script('memory.counted = 3\nawait wait(0.3)\nset_flag(&"switch_3")'),
				_script('set_value(&"variable_1", memory.counted + 1)'),
			]
			as Array[WgEventCommand]
		)
	)
	await _run(6)
	assert_bool(_world.story.has(&"switch_3")).is_false()
	assert_bool(_world.story.has_value(&"variable_1")).is_false()
	await _run(30)
	assert_bool(_world.story.has(&"switch_3")).is_true()
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(4)


## Two characters imposed a route at once: 7 goes one cell, 8 three.
func _two_routes() -> void:
	for moved: Array in [[Vector2i(2, 4), 7, 1], [Vector2i(2, 8), 8, 3]]:
		var steps := []
		steps.resize(moved[2])
		steps.fill(WgMoveStep.Kind.MOVE_RIGHT)
		var event := _event(moved[0], [Events.page()] as Array[WgEventPage], moved[1])
		_world.events.routes.force_route(event, Moves.route(steps))


func test_a_script_waits_in_its_middle_for_every_move_imposed() -> void:
	_two_routes()
	var source := (
		'set_flag(&"switch_3")\nawait moves_ended()\n'
		+ 'set_value(&"variable_1", character(7).cell.x)\n'
		+ 'set_value(&"variable_2", character(8).cell.x)'
	)
	_autorun([_script(source), Events.switch_on()] as Array[WgEventCommand])
	await _run(5)
	assert_bool(_world.story.has(&"switch_3")).is_true()
	assert_bool(_world.story.has_value(&"variable_1")).is_false()
	assert_bool(_world.story.has(&"switch_1")).is_false()
	await _run(150)
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(3)
	assert_int(int(_world.story.value(&"variable_2"))).is_equal(5)
	assert_bool(_world.story.has(&"switch_1")).is_true()


func test_a_script_waits_in_its_middle_for_one_character_s_moves_the_others_going_on() -> void:
	_two_routes()
	_autorun(
		(
			[_script('await moves_ended(7)\nset_value(&"variable_2", character(8).cell.x)')]
			as Array[WgEventCommand]
		)
	)
	await _run(150)
	assert_int(int(_world.story.value(&"variable_2"))).is_between(3, 4)


func test_with_no_move_to_wait_for_a_script_goes_on_at_once() -> void:
	_autorun(
		(
			[_script('await moves_ended()\nawait moves_ended(99)\nset_flag(&"switch_3")')]
			as Array[WgEventCommand]
		)
	)
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_3")).is_true()


func test_a_route_s_step_never_waits_for_its_own_route() -> void:
	var event := _event(Vector2i(2, 4), [Events.page()] as Array[WgEventPage], 7)
	var moves := Moves.route([WgMoveStep.Kind.CALL, WgMoveStep.Kind.MOVE_RIGHT])
	moves.steps[0].call = 'await moves_ended()\nset_flag(&"switch_6")'
	_world.events.routes.force_route(event, moves)
	_world.events.advance(1.0 / 60.0)
	assert_bool(_world.story.has(&"switch_6")).is_true()
	assert_bool(_world.events.routes.any_forced_route()).is_true()


func test_a_script_that_does_not_compile_is_logged_once_with_its_place_and_skipped() -> void:
	_autorun([_script("func broken(:"), Events.switch_on()] as Array[WgEventCommand])
	await (
		assert_error(func() -> void: await _run(3))
		. is_runtime_error("Parse Error: Expected parameter name.")
	)
	assert_bool(_world.story.has(&"switch_1")).is_true()
	assert_array(_logged("Event1 page 1, command 1: its script does not compile")).has_size(1)
	await (
		assert_error(func() -> void: _holds("((", null))
		. is_runtime_error("Parse Error: Expected grouping expression.")
	)
	assert_bool(_holds("((", null)).is_false()
	assert_array(_logged("its script does not compile")).has_size(2)


func test_a_script_condition_answers_with_the_engine_s_words() -> void:
	var watcher := _event(Vector2i(5, 2), [Events.page()])
	_world.story.set_flag(&"switch_1")
	_world.story.set_value(&"variable_2", 4)
	assert_bool(_holds('flag(&"switch_1") and value(&"variable_2") > 3', watcher)).is_true()
	assert_bool(_holds('flag(&"switch_1") and not (value(&"variable_2") > 3)', watcher)).is_false()
	assert_bool(_holds("sees_player(4)", watcher)).is_true()
	assert_bool(_holds("player_in_line(2, Vector2i.DOWN)", watcher)).is_false()
	assert_bool(_holds("42", watcher)).is_false()
	assert_array(_logged("not true or false")).has_size(1)


func test_the_project_s_context_gives_its_own_words_a_wrong_one_is_logged() -> void:
	var path := _world.sandbox.write(
		"game_context.gd",
		'extends WgScriptContext\n\nfunc greet() -> void:\n\tset_flag(&"switch_9")\n'
	)
	_world.sandbox.set_setting(WgScriptContext.SETTING, path)
	_autorun([_script("greet()")] as Array[WgEventCommand])
	await _run(3)
	assert_bool(_world.story.has(&"switch_9")).is_true()
	var wrong := _world.sandbox.write("not_a_context.gd", "extends RefCounted\n")
	_world.sandbox.set_setting(WgScriptContext.SETTING, wrong)
	assert_bool(_holds('flag(&"switch_9")', null)).is_true()
	assert_array(_logged("is not a script extending WgScriptContext")).has_size(1)


func test_a_route_step_runs_its_script_one_not_written_says_its_ruby() -> void:
	var page := Events.page()
	page.move_type = WgEventPage.MoveType.ROUTE
	page.move_frequency = 6
	page.move_route = Moves.route([WgMoveStep.Kind.CALL, WgMoveStep.Kind.CALL], true)
	page.move_route.steps[0].call = 'set_flag(&"switch_6")\nset_value(&"variable_6", this.event_id)'
	page.move_route.steps[1].original = "Mod.wave(1)"
	_event(Vector2i(2, 2), [page] as Array[WgEventPage], 7)
	await _run(3)
	assert_bool(_world.story.has(&"switch_6")).is_true()
	assert_int(int(_world.story.value(&"variable_6"))).is_equal(7)
	assert_array(_logged("a route's script to write: Mod.wave(1)")).has_size(1)


func test_the_party_s_words_give_a_pokemon_and_name_the_trainer() -> void:
	var pichu := WgSpecies.new()
	pichu.id = &"pichu"
	pichu.forms.append(WgSpeciesForm.new())
	_world.species.register(pichu)
	_world.trainer.reset()
	_world.pokemon.reset()
	_autorun(
		(
			[
				_script(
					(
						'set_flag(&"switch_1", give_pokemon(&"pichu", 7, {nickname = "Zap"}))\n'
						+ 'set_flag(&"switch_2", give_pokemon(&"mew", 5))\n'
						+ (
							'set_value(&"variable_1", '
							+ 'party.size())\nset_value(&"variable_2", trainer.id)'
						)
					)
				)
			]
			as Array[WgEventCommand]
		)
	)
	await _run(3)
	assert_bool(_world.story.has(&"switch_1")).is_true()
	assert_bool(_world.story.has(&"switch_2")).is_false()
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(1)
	assert_int(int(_world.story.value(&"variable_2"))).is_equal(_world.trainer.id)
	var given := _world.party.at(0)
	assert_array([given.species, given.level, given.nickname]).is_equal([&"pichu", 7, "Zap"])
	assert_bool(_world.pokedex.is_caught(&"pichu")).is_true()


func test_the_bag_s_words_give_an_item_as_any_gift_its_jingle_with_it() -> void:
	var bell := WgItem.new()
	bell.id = &"bell"
	bell.consumed = false
	_world.items.register(bell)
	var gifts: Array[String] = []
	_world.bag.given.connect(
		func(id: StringName, count: int) -> void: gifts.append("%s %d" % [id, count])
	)
	_autorun(
		(
			[
				_script(
					(
						'set_flag(&"switch_1", give_item(&"bell"))\n'
						+ 'set_flag(&"switch_2", give_item(&"bell"))'
					)
				)
			]
			as Array[WgEventCommand]
		)
	)
	await _run(3)
	# One Bell only: the second does not fit, and is not announced.
	assert_array([_world.story.has(&"switch_1"), _world.story.has(&"switch_2"), gifts]).is_equal(
		[true, false, ["bell 1"]]
	)


func test_the_pc_s_words_store_an_item_and_count_it_the_bag_left_as_it_is() -> void:
	var potion := WgItem.new()
	potion.id = &"potion"
	_world.items.register(potion)
	_autorun(
		(
			[
				_script(
					(
						'set_flag(&"switch_1", store_item(&"potion", 3))\n'
						+ 'set_flag(&"switch_2", store_item(&"nope"))\n'
						+ 'set_value(&"variable_1", stored_count(&"potion"))'
					)
				)
			]
			as Array[WgEventCommand]
		)
	)
	await _run(3)
	assert_array([_world.story.has(&"switch_1"), _world.story.has(&"switch_2")]).is_equal(
		[true, false]
	)
	assert_int(_world.story.value(&"variable_1")).is_equal(3)
	assert_array([_world.pc.count(&"potion"), _world.bag.count(&"potion")]).is_equal([3, 0])


func test_a_pokemon_given_to_a_full_party_goes_to_a_box() -> void:
	var pichu := WgSpecies.new()
	pichu.id = &"pichu"
	pichu.forms.append(WgSpeciesForm.new())
	_world.species.register(pichu)
	_world.pokemon.reset()
	for _index in _world.party.config().size:
		_world.party.add(_world.pokemon.make(&"pichu", 5))
	_autorun([_script('set_flag(&"switch_1", give_pokemon(&"pichu", 7))')] as Array[WgEventCommand])
	await _run(3)
	assert_bool(_world.story.has(&"switch_1")).is_true()
	assert_int(_world.boxes.at(0, 0).level).is_equal(7)
