extends GdUnitTestSuite

# A visit to a Safari Zone (`WgSafariService`): the balls it gives and takes
# back, the steps it counts, its end after the last step or the battle of
# the last ball, said, the player at the exit; the save and the command.

const World := preload("res://tests/support/battle_screen_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const Run := preload("res://addons/wildgrass/events/event_run.gd")

const BALL := &"safari_ball"
const STEP := 1.0 / 60.0

var _world: World
var _safari: WgSafariService
var _config: WgSafariConfig
var _ends: Array[StringName] = []


func before_test() -> void:
	_world = World.new(self)
	for species: WgSpecies in _world.species.all():
		species.forms[0].catch_rate = 45
	var ball := WgItem.new()
	ball.id = BALL
	ball.kind = &"ball"
	ball.battle_usable = true
	ball.data = {"catch_rate": 1.5}
	_world.items.register(ball)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])
	_safari = _world.services.safari
	_config = _safari.config()
	_config.end_text = ""
	_ends = []
	_safari.ended.connect(func(reason: StringName) -> void: _ends.append(reason))


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _balls() -> int:
	return _world.bag.count(BALL)


func _walk(count: int, counted := true) -> void:
	for _step in count:
		_world.walkers.traveller_stepped.emit(counted)


## A wild battle, `inputs` pressed; its result.
func _battle(inputs: Array, more := {}) -> StringName:
	_world.inputs.assign(inputs)
	var found := {"species": &"flamon", "level": 5, "nature": &"hardy"}
	found.merge(more, true)
	return await _world.run(func() -> StringName: return await _world.battles.start_wild(found))


## Two maps saved, zone and gate, the player on zone, the exit gate (5, 6).
func _on_the_zone() -> WgWalker:
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["zone", "gate"]:
		var made := build.map(&"", Vector2i(12, 12))
		MapBuilder.spawn(made, "Spawn", _world.tiles.center_of(Vector2i(1, 1)), Vector2i.UP)
		build.save(id, made)
	_world.map({}, Vector2i(12, 12))
	var player := _world.walker(Vector2i(0, 0))
	_world.maps.traveller = player
	await _world.maps.go_to(&"zone", &"Spawn")
	_config.exit_map = "gate"
	_config.exit_cell = Vector2i(5, 6)
	return player


func test_entering_gives_the_balls_and_steps_asked_or_the_config_s() -> void:
	var entered := [0]
	_safari.entered.connect(func() -> void: entered[0] += 1)
	assert_array([_safari.is_on(), _safari.steps_left(), _safari.balls_left()]).is_equal(
		[false, 0, 0]
	)
	assert_bool(_safari.enter(12, 40)).is_true()
	assert_array([_safari.is_on(), _safari.steps_left(), _safari.balls_left(), _balls()]).is_equal(
		[true, 40, 12, 12]
	)
	_safari.leave()
	assert_bool(_safari.enter()).is_true()
	assert_array([_safari.steps_left(), _safari.balls_left(), _balls()]).is_equal([500, 30, 30])
	assert_int(entered[0]).is_equal(2)


func test_a_second_visit_or_balls_the_bag_cannot_take_are_refused() -> void:
	_safari.enter(5, 40)
	assert_bool(_safari.enter(9, 9)).is_false()
	assert_array([_safari.steps_left(), _balls()]).is_equal([40, 5])
	_safari.leave()
	_world.items.bag_config().max_count = 20
	assert_bool(_safari.enter(21, 40)).is_false()
	assert_array([_safari.is_on(), _balls()]).is_equal([false, 0])
	for said: String in ["a visit is under way", "the bag cannot take 21"]:
		assert_bool(_world.logged.any(func(line: String) -> bool: return said in line)).is_true()


func test_leaving_takes_back_the_balls_left_of_those_given_only() -> void:
	_world.bag.add(BALL, 3)
	_safari.enter(10, 40)
	assert_int(_safari.balls_left()).is_equal(10)
	_world.bag.remove(BALL, 4)
	assert_int(_safari.balls_left()).is_equal(6)
	assert_bool(_safari.leave()).is_true()
	assert_array([_safari.is_on(), _balls(), _ends]).is_equal([false, 3, [&"left"]])
	assert_bool(_safari.leave()).is_false()
	assert_int(_ends.size()).is_equal(1)
	# Found in the zone: the player's.
	_safari.enter(10, 40)
	_world.bag.add(BALL, 2)
	assert_int(_safari.balls_left()).is_equal(10)
	_safari.leave()
	assert_int(_balls()).is_equal(5)


func test_only_counted_steps_of_a_visit_with_a_limit_count() -> void:
	_walk(3)
	_safari.enter(5, 10)
	_walk(4)
	_walk(5, false)
	assert_array([_safari.steps_left(), _safari.has_ended()]).is_equal([6, false])
	_walk(6)
	assert_array([_safari.steps_left(), _safari.has_ended()]).is_equal([0, true])
	_safari.leave()
	assert_bool(_safari.has_ended()).is_false()
	_safari.enter(5, 0)
	_walk(1000)
	assert_array([_safari.steps_left(), _safari.has_ended()]).is_equal([-1, false])


func test_the_last_step_s_end_is_said_the_balls_back_the_player_at_the_exit() -> void:
	var player := await _on_the_zone()
	_config.end_text = "wg.safari.over"
	_safari.enter(5, 1)
	player.step(Vector2i.RIGHT)
	player.advance(1.0)
	for _frame in 3:
		await await_idle_frame()
	var box := _world.dialogue.box
	box.set_process(false)
	box.advance(10.0)
	assert_str(box.shown_text()).is_equal("Your Safari Game is over!")
	assert_array([_world.maps.current_id, _balls(), _world.walkers.is_busy(player)]).is_equal(
		[&"zone", 0, true]
	)
	assert_array(_ends).is_empty()
	_world.press("ui_accept")
	await _arrived()
	assert_array([_world.maps.current_id, player.cell, player.facing]).is_equal(
		[&"gate", Vector2i(5, 6), Vector2i.DOWN]
	)
	assert_array([_ends, _safari.is_on()]).is_equal([[&"steps"], false])


## Waits until the visit's end is told.
func _arrived() -> void:
	for _frame in 300:
		if not _ends.is_empty():
			break
		await await_idle_frame()


func test_the_message_closed_as_the_game_quits_sends_the_player_nowhere_at_once() -> void:
	await _on_the_zone()
	_config.end_text = "wg.safari.over"
	_safari.enter(5, 1)
	_walk(1)
	_safari.play()
	await await_idle_frame()
	assert_bool(_world.dialogue.is_open()).is_true()
	_world.dialogue.box.free()
	# Read as the box is freed: a game quitting has no other frame.
	assert_array([_world.maps.is_changing, _ends]).is_equal([false, []])
	await _arrived()


func test_no_wild_battle_starts_on_the_last_step() -> void:
	var player := await _on_the_zone()
	_config.exit_map = ""
	var fake := AlwaysMet.new(
		_world.paths,
		_world.logger,
		_world.config,
		_world.maps,
		_world.story,
		_world.species,
		_world.tiles,
		_world.hooks,
		_world.pokedex,
		_world.dialogue
	)
	_world.walkers.encounters = fake
	_safari.enter(5, 2)
	for _step in 2:
		player.step(Vector2i.RIGHT)
		player.advance(1.0)
		await await_idle_frame()
	assert_array([fake.met, _ends]).is_equal([1, [&"steps"]])
	# No exit: the player stays there.
	assert_array([_world.maps.current_id, player.cell]).is_equal([&"zone", Vector2i(3, 1)])


func test_a_wild_battle_of_a_visit_is_a_safari_one() -> void:
	var seen := []
	_world.opened = func(screen: WgBattleScreen) -> void: seen.append(screen.battle.setup.safari)
	var run := ["ui_down", "ui_right", "ui_accept"]
	_safari.enter(5, 40)
	await _battle(run)
	await _battle(run, {"safari": false})
	_safari.leave()
	await _battle(run)
	assert_array(seen).is_equal([true, false, false])


func test_a_mode_set_by_the_game_has_safari_battles_no_step_counted_no_end() -> void:
	await _on_the_zone()
	var seen := []
	_world.opened = func(screen: WgBattleScreen) -> void: seen.append(screen.battle.setup.safari)
	var run := ["ui_down", "ui_right", "ui_accept"]
	_world.story.set_value(&"variable_50", 5)
	# No variable named: nothing read.
	assert_bool(_safari.in_zone()).is_false()
	_config.mode_variable = "variable_50"
	assert_array([_safari.in_zone(), _safari.is_on()]).is_equal([true, false])
	await _battle(run)
	_walk(600)
	assert_array([_ends, _world.maps.current_id, _safari.has_ended()]).is_equal(
		[[], &"zone", false]
	)
	assert_int(_world.story.value(&"variable_50")).is_equal(5)
	_world.story.set_value(&"variable_50", 1)
	assert_bool(_safari.in_zone()).is_false()
	await _battle(run)
	assert_array(seen).is_equal([true, false])


func test_a_visit_holds_the_mode_then_puts_it_back_to_0() -> void:
	_safari.enter(1, 1)
	_safari.leave()
	assert_bool(_world.story.has_value(&"variable_50")).is_false()
	assert_bool(_world.story.has_value(&"")).is_false()
	_config.mode_variable = "variable_50"
	_safari.enter(1, 1)
	assert_array([_world.story.value(&"variable_50"), _safari.in_zone()]).is_equal([5, true])
	_walk(1)
	await _safari.play()
	assert_array([_world.story.value(&"variable_50"), _safari.in_zone()]).is_equal([0, false])
	# A game loaded: the variable is the story's to bring back.
	_world.story.set_value(&"variable_50", 5)
	_safari.restore({})
	assert_int(_world.story.value(&"variable_50")).is_equal(5)


func test_the_battle_of_the_last_ball_over_the_visit_ends() -> void:
	await _on_the_zone()
	_world.bag.add(BALL, 1)
	_safari.enter(1, 40)
	# Run away, the ball kept: the visit goes on.
	await _battle(["ui_down", "ui_right", "ui_accept"])
	assert_array([_safari.is_on(), _ends]).is_equal([true, []])
	(_world.items.item(BALL).data as Dictionary)["always"] = true
	assert_str(await _battle(["ui_accept", "ui_down", "ui_accept"])).is_equal("caught")
	assert_array([_ends, _safari.is_on(), _balls()]).is_equal([[&"balls"], false, 1])
	assert_str(_world.maps.current_id).is_equal("gate")


func test_the_end_stops_the_event_list_the_player_sent_away() -> void:
	await _on_the_zone()
	_safari.enter(1, 1)
	var run: Run = _world.events.main
	run.setup([WgEventCommand.new()] as Array[WgEventCommand], null)
	assert_bool(run.is_running()).is_true()
	var sent := _world.events.sent_back
	_safari.step(true)
	assert_bool(await _safari.play()).is_true()
	assert_array([run.is_running(), _world.events.sent_back - sent]).is_equal([false, 1])
	# Ended: nothing more to play.
	assert_bool(await _safari.play()).is_false()
	assert_int(_ends.size()).is_equal(1)


func test_an_exit_with_no_map_is_said_the_player_staying() -> void:
	await _on_the_zone()
	_config.exit_map = "nowhere"
	_safari.enter(1, 1)
	_safari.step(true)
	var sent := _world.events.sent_back
	await _safari.play()
	assert_array([_world.maps.current_id, _ends, _world.events.sent_back]).is_equal(
		[&"zone", [&"steps"], sent]
	)
	assert_bool(_world.logged.any(func(line: String) -> bool: return "nowhere" in line)).is_true()


func test_a_black_out_ends_the_visit_unsaid() -> void:
	_config.end_text = "wg.safari.over"
	_safari.enter(5, 40)
	_world.hooks.run(&"blacked_out", [null])
	assert_array([_safari.is_on(), _balls(), _ends, _world.dialogue.is_open()]).is_equal(
		[false, 0, [&"left"], false]
	)


func test_the_save_keeps_the_visit_and_a_new_game_has_none() -> void:
	assert_bool(_world.save.has_part(&"safari")).is_true()
	_world.bag.add(BALL, 2)
	_safari.enter(5, 40)
	_walk(39)
	_world.bag.remove(BALL, 1)
	var saved := _safari.state()
	_walk(1)
	var over := _safari.state()
	_safari.reset()
	assert_array([_safari.is_on(), _safari.has_ended()]).is_equal([false, false])
	_safari.restore(saved)
	(
		assert_array(
			[_safari.is_on(), _safari.steps_left(), _safari.balls_left(), _safari.has_ended()]
		)
		. is_equal([true, 1, 4, false])
	)
	# Saved between its last step and its end: the end still to play.
	_safari.restore(over)
	assert_bool(_safari.has_ended()).is_true()
	# An older file: no visit.
	_safari.restore({})
	assert_bool(_safari.is_on()).is_false()


func test_the_command_enters_with_what_it_says_then_leaves() -> void:
	var enter := WgEventSafari.new()
	enter.balls = 7
	enter.steps = 0
	var leave := WgEventSafari.new()
	leave.action = WgEventSafari.Action.LEAVE
	var run := Run.new(_world.events)
	run.setup([enter] as Array[WgEventCommand], null)
	run.advance(STEP)
	assert_array([_safari.balls_left(), _safari.steps_left(), run.is_running()]).is_equal(
		[7, -1, false]
	)
	run = Run.new(_world.events)
	run.setup([leave, WgEventSafari.new()] as Array[WgEventCommand], null)
	run.advance(STEP)
	assert_array([_ends, _safari.balls_left(), _safari.steps_left()]).is_equal([[&"left"], 30, 500])


## A wild Pokémon at every step, those met counted.
class AlwaysMet:
	extends WgEncountersService

	var met := 0

	func roll(_walker: WgWalker, _counted := true) -> Dictionary:
		return {"species": &"flamon"}

	func meet(_pokemon: Dictionary) -> bool:
		met += 1
		return true
