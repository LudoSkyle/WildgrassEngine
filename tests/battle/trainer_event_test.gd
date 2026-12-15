extends GdUnitTestSuite

# An event's trainer battle (feature 33, step 7c): `WgEventTrainerBattle`,
# the list waiting for it, its local switches, a battle that may be lost,
# the list stopped after a defeat that sends the player back.

const World := preload("res://tests/support/battle_screen_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const EventRun := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.events.battles = _world.battles


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Joey (or `id`), its party one Flamon of `level`, registered.
func _joey(level: int, id := &"joey") -> void:
	var trainer := WgTrainer.new()
	trainer.id = id
	trainer.title = "Youngster"
	trainer.name = "Joey"
	trainer.party.assign([{"species": &"flamon", "level": level, "moves": [&"tackle"]}])
	_world.battles.trainers.register(trainer)


## Event 1 on the map shown.
func _event() -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event1"
	event.event_id = 1
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(Vector2i(4, 4))
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	return event


## A list, not the main one, of event 1 on a map: `command`, then `peek`.
func _list(command: WgEventCommand, peek: Peek, event: WgEvent = null) -> EventRun:
	if event == null:
		_world.map({}, Vector2i(12, 12))
		event = _event()
	var running := EventRun.new(_world.events)
	running.setup([command, peek] as Array[WgEventCommand], event)
	return running


## Joey's battle, its music `music`; the rest as by default.
func _command(can_lose := false, music := &"") -> WgEventTrainerBattle:
	var command := WgEventTrainerBattle.new()
	command.trainer = &"joey"
	if can_lose:
		command.can_lose = true
	command.music = music
	return command


## Advances `running` 0.1 s a step, pressing the inputs whenever the battle
## waits for the player, until it ends; true if a battle was fought.
func _play(running: EventRun) -> bool:
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var battled := false
	for _step in 3000:
		running.advance(0.1)
		var top := _world.screens.top()
		if (
			top is WgBattleScreen
			and (top as WgBattleScreen).phase in [&"menu", &"moves"]
			and not _world.inputs.is_empty()
		):
			battled = true
			_world.press(_world.inputs.pop_front())
		elif top != null and top.has_method(&"advance"):
			top.call(&"advance", 0.1)
		elif not running.is_running():
			break
		await get_tree().process_frame
	return battled


func test_won_its_switch_a_off_b_on_before_the_list_goes_on() -> void:
	# Its own trainer: Joey would win.
	_joey(100)
	_joey(5, &"lass")
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var peek := Peek.new()
	var command := _command()
	command.trainer = &"lass"
	var running := _list(command, peek)
	var a := running.local_switch("A")
	var b := running.local_switch("B")
	_world.story.set_flag(a)
	peek.look = func() -> Array:
		return [_world.story.has(a), _world.story.has(b), _world.battle_screen() == null]
	assert_bool(await _play(running)).is_true()
	assert_array(peek.seen).is_equal([[false, true, true]])
	assert_bool(running.is_running()).is_false()


func test_lost_when_it_may_be_a_off_b_still_off_the_list_goes_on() -> void:
	_joey(100)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	var peek := Peek.new()
	var running := _list(_command(true), peek)
	var a := running.local_switch("A")
	var b := running.local_switch("B")
	_world.story.set_flag(a)
	peek.look = func() -> Array: return [_world.story.has(a), _world.story.has(b)]
	assert_bool(await _play(running)).is_true()
	assert_array(peek.seen).is_equal([[false, false]])
	# Not sent back: the party stays as the battle left it.
	assert_int(_world.party.at(0).hp).is_equal(0)


func test_lost_and_sent_back_the_list_stops_a_off_b_off_on_the_map_left() -> void:
	_joey(100)
	(_world.config.get_config(&"map") as WgMapConfig).numbers[3] = &"town"
	var build := MapBuilder.new(_world.sandbox)
	for id: String in ["field", "town"]:
		var made := build.map(&"", Vector2i(12, 12))
		MapBuilder.spawn(made, "Spawn", _world.tiles.center_of(Vector2i(1, 1)), Vector2i.DOWN)
		build.save(id, made)
	_world.map({}, Vector2i(12, 12))
	_world.maps.traveller = _world.walker(Vector2i(0, 0), WgPlayerInput.new())
	await _world.maps.go_to(&"field", &"Spawn")
	var rules := _world.battles.config()
	rules.return_map_variable = "variable_47"
	rules.return_x_variable = "variable_48"
	rules.return_y_variable = "variable_49"
	for value: Array in [[&"variable_47", 3], [&"variable_48", 5], [&"variable_49", 6]]:
		_world.story.set_value(value[0], value[1])
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 5)])
	var peek := Peek.new()
	var running := _list(_command(), peek, _event())
	var a := running.local_switch("A")
	var b := running.local_switch("B")
	_world.story.set_flag(a)
	assert_bool(await _play(running)).is_true()
	# The list stops as the player is sent back; the battle returns after.
	for _frame in 300:
		if not _world.story.has(a):
			break
		var top := _world.screens.top()
		if top != null and top.has_method(&"advance"):
			top.call(&"advance", 0.1)
		await get_tree().process_frame
	assert_str(_world.maps.current_id).is_equal("town")
	assert_bool(running.is_running()).is_false()
	assert_array(peek.seen).is_empty()
	assert_array([_world.story.has(a), _world.story.has(b)]).is_equal([false, false])


func test_no_battle_played_no_switch_changes_and_no_wild_one_instead() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	_world.encounters.start = _world.battles.start_wild
	_world.encounters.pending = {"species": &"flamon", "level": 5}
	var peek := Peek.new()
	var command := _command()
	command.trainer = &""
	var running := _list(command, peek)
	var a := running.local_switch("A")
	_world.story.set_flag(a)
	peek.look = func() -> bool: return _world.story.has(a)
	assert_bool(await _play(running)).is_false()
	assert_array(peek.seen).is_equal([true])
	assert_dict(_world.encounters.pending).is_not_empty()
	# Joey known, the party unable to fight: none either.
	_joey(5)
	_world.party.at(0).hp = 0
	command.trainer = &"joey"
	peek.seen.clear()
	running.setup([command, peek] as Array[WgEventCommand], running.event)
	assert_bool(await _play(running)).is_false()
	assert_array(peek.seen).is_equal([true])


func test_its_switches_left_empty_change_nothing() -> void:
	_joey(5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	# No switch turned off: the event's others stay as they are.
	var command := _command()
	command.disable = ""
	var running := _list(command, Peek.new())
	var a := running.local_switch("A")
	var unnamed := running.local_switch("")
	_world.story.set_flag(a)
	_world.story.set_flag(unnamed)
	assert_bool(await _play(running)).is_true()
	assert_array([_world.story.has(a), _world.story.has(unnamed)]).is_equal([true, true])
	assert_bool(_world.story.has(running.local_switch("B"))).is_true()
	# No switch turned on.
	_world.story.clear_flag(unnamed)
	command.disable = "A"
	command.enable = ""
	_world.party.at(0).hp = _world.party.at(0).max_hp()
	running.setup([command] as Array[WgEventCommand], running.event)
	assert_bool(await _play(running)).is_true()
	assert_bool(_world.story.has(a)).is_false()
	assert_array([_world.story.has(unnamed), _world.story.has(&"")]).is_equal([false, false])


func test_its_music_plays_for_its_battle() -> void:
	_joey(5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var running := _list(_command(false, &"duel"), Peek.new())
	assert_bool(await _play(running)).is_true()
	assert_array(_world.fake_audio.played).contains(["music duel 1.0"])


func test_beside_an_unknown_second_trainer_or_ally_no_battle_is_played() -> void:
	_joey(5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	for beside: String in ["with_trainer", "ally_trainer"]:
		var command := _command()
		command.set(beside, &"nobody")
		var running := _list(command, Peek.new())
		var a := running.local_switch("A")
		_world.story.set_flag(a)
		assert_bool(await _play(running)).is_false()
		assert_bool(_world.story.has(a)).is_true()


func test_with_no_battles_it_is_reported_and_the_list_goes_on() -> void:
	_world.events.battles = null
	var warned: Array[String] = []
	_world.events.log.logged.connect(
		func(_level: int, _channel: StringName, message: String) -> void: warned.append(message)
	)
	_joey(5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var peek := Peek.new()
	var running := _list(_command(), peek)
	var a := running.local_switch("A")
	_world.story.set_flag(a)
	peek.look = func() -> bool: return _world.story.has(a)
	assert_bool(await _play(running)).is_false()
	assert_array(peek.seen).is_equal([true])
	assert_array(warned).contains(["not handled yet: a trainer battle (no battles)"])


func test_by_variables_its_trainers_are_the_values_named_as_the_battle_starts() -> void:
	_joey(100, &"trainer_0")
	_joey(5, &"trainer_7")
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var command := WgEventTrainerBattle.new()
	command.by_variables = true
	command.trainer_variable = 8
	command.with_variable = 35
	command.third_variable = 37
	command.ally_variable = 36
	command.second_ally_variable = 38
	command.id_format = "trainer_%d"
	command.trainer = &"trainer_0"
	var peek := Peek.new()
	var running := _list(command, peek)
	peek.look = func() -> StringName: return running.battle_result
	# Its own `trainer` aside: the variable's, read as the battle starts; a
	# second one and an ally of 0, none.
	_world.story.set_value(&"variable_8", 7)
	assert_bool(await _play(running)).is_true()
	assert_array(peek.seen).is_equal([&"won"])
	# A second one named, a third, a second ally: one unknown, no battle.
	var others: Array[StringName] = [&"variable_35", &"variable_37", &"variable_38"]
	for number in others:
		for each in others:
			_world.story.set_value(each, 0)
		_world.story.set_value(number, 3)
		_world.party.at(0).hp = _world.party.at(0).max_hp()
		peek.seen.clear()
		running.setup([command, peek] as Array[WgEventCommand], running.event)
		assert_bool(await _play(running)).is_false()
		assert_array(peek.seen).is_equal([&""])


func test_its_branches_read_how_its_own_battle_ended_none_if_not_played() -> void:
	_joey(5)
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var won := WgEventIf.new()
	won.kind = WgEventIf.Kind.BATTLE_RESULT
	won.results.assign([&"won"])
	var fled := WgEventIf.new()
	fled.kind = WgEventIf.Kind.BATTLE_RESULT
	fled.results.assign([&"fled", &"blown_away"])
	var peek := Peek.new()
	var running := _list(_command(), peek)
	# Then a battle not played, after the one won: no branch.
	var unknown := _command()
	unknown.trainer = &"nobody"
	running.list.append_array([unknown, peek])
	peek.look = func() -> Array: return [won.holds(running), fled.holds(running)]
	assert_bool(await _play(running)).is_true()
	assert_array(peek.seen).is_equal([[true, false], [false, false]])


func test_its_branches_read_its_own_wild_battle_s_result_too() -> void:
	_world.encounters.start = _world.battles.start_wild
	_world.encounters.pending = {"species": &"flamon", "level": 2, "nature": &"hardy"}
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 100)])
	var won := WgEventIf.new()
	won.kind = WgEventIf.Kind.BATTLE_RESULT
	won.results.assign([&"won"])
	var peek := Peek.new()
	var running := _list(WgEventWildBattle.new(), peek)
	# Then a wild battle with no Pokémon met: none played, no branch.
	running.list.append_array([WgEventWildBattle.new(), peek])
	peek.look = func() -> Array: return [won.holds(running), running.battle_result]
	assert_bool(await _play(running)).is_true()
	assert_array(peek.seen).is_equal([[true, &"won"], [false, &""]])
	# Another's battle, ended after: not its own.
	_world.battles.ended.emit(&"lost")
	assert_str(running.battle_result).is_empty()


func test_a_trainer_battle_s_team_fights_for_the_player_the_rest_of_the_party_aside() -> void:
	_joey(5)
	var aside := _world.make(&"plainmon", [&"tackle"], 50)
	var chosen := _world.make(&"plainmon", [&"tackle"], 50)
	_world.add_party([aside, chosen])
	var before := [aside.moves[0].pp, chosen.moves[0].pp]
	_world.inputs.assign(["ui_accept", "ui_accept"])
	var result := await _world.run(
		func() -> StringName: return await _world.battles.start_trainer(&"joey", {"team": [chosen]})
	)
	assert_str(result).is_equal("won")
	# Only the team's Pokémon used its move.
	assert_int(aside.moves[0].pp).is_equal(before[0])
	assert_int(chosen.moves[0].pp).is_less(before[1])


## Records what `look` answers when the list reaches it.
class Peek:
	extends WgEventCommand
	var look := func() -> bool: return true
	var seen: Array = []

	func run(_running: _Run) -> bool:
		seen.append(look.call())
		return true
