extends GdUnitTestSuite

# Studio's words for the mining game: `mining_game`, its question and the
# Explorer Kit, the game played, the event erased; `mining`, the record and
# the modes as Studio's scripts read and set them.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

var _world: World


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	var kit := WgItem.new()
	kit.id = &"explorer_kit"
	kit.name = "Explorer Kit"
	_world.items.register(kit)
	_world.services.mining.first_time = false


func after_test() -> void:
	StudioWords.remove()
	_world.root.free()
	_world.cleanup()


## Runs `source` as a list of `event` would, without waiting; its run,
## `[ended]` once done.
func _start(source: String, event: WgEvent, ended: Array) -> _Run:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], event)
	var running := func() -> void:
		await run.run_script(source)
		ended.append(true)
	running.call()
	return run


func _event(title: String) -> WgEvent:
	var event := _world.event_at(Vector2i(5, 5), 3)
	event.title = title
	return event


func _write() -> String:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
	return _world.dialogue.box.shown_text()


func _frames(count := 2) -> void:
	for each in count:
		await get_tree().process_frame


func test_without_the_explorer_kit_the_wall_or_the_rock_is_only_said() -> void:
	for row: Array in [
		["§miningwall1", "The wall is bulging slightly."],
		["§miningrock1", "It seems the rock could be mined."],
	]:
		var event := _event(row[0])
		var ended := []
		var run := _start("await mining_game()", event, ended)
		await _frames()
		assert_str(_write()).is_equal(row[1])
		_world.press("ui_accept")
		await _frames()
		assert_array(ended).is_equal([true])
		assert_object(_world.screens.top()).is_null()
		assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)
		assert_bool(event.erased).is_false()
		assert_int(_world.services.mining.launched).is_equal(0)


func test_with_the_kit_no_plays_nothing_yes_a_game_then_the_event_erased() -> void:
	_world.bag.add(&"explorer_kit")
	var event := _event("§miningrock2")
	var ended := []
	_start("await mining_game(3)", event, ended)
	await _frames()
	assert_str(_write()).is_equal("It seems the rock could be mined. Try mining into it?")
	_world.press("ui_down")
	_world.press("ui_accept")
	await _frames()
	assert_array(ended).is_equal([true])
	assert_object(_world.screens.top()).is_null()
	ended.clear()
	var run := _start("await mining_game(3)", event, ended)
	await _frames()
	assert_str(_write()).is_equal("It seems the rock could be mined. Try mining into it?")
	_world.press("ui_accept")
	await _frames()
	var screen := _world.screens.top() as WgMiningScreen
	assert_object(screen).is_not_null()
	assert_int(screen.grid.items.size()).is_equal(3)
	assert_int(_world.services.mining.launched).is_equal(1)
	assert_array(ended).is_empty()
	screen.close()
	await _frames()
	assert_array(ended).is_equal([true])
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)
	assert_bool(event.erased).is_true()


func test_a_game_kept_on_asked_its_items_named() -> void:
	_world.bag.add(&"explorer_kit")
	var event := _event("miningwall1")
	var ended := []
	_start(
		'await mining_game([&"red_shard", &"fire_stone", &"flame_plate"], {"delete_after": false})',
		event,
		ended
	)
	await _frames()
	assert_str(_write()).is_equal("The wall is bulging slightly. Try digging into it?")
	_world.press("ui_accept")
	await _frames()
	var screen := _world.screens.top() as WgMiningScreen
	var ids: Array = screen.grid.items.map(
		func(piece: WgMiningPiece) -> String: return str(piece.id)
	)
	ids.sort()
	assert_array(ids).is_equal(["fire_stone", "flame_plate", "red_shard"])
	screen.close()
	await _frames()
	assert_array(ended).is_equal([true])
	assert_bool(event.erased).is_false()


func test_mining_reads_and_sets_the_record_and_the_modes_by_studio_s_names() -> void:
	var mining := _world.services.mining
	mining.launched = 4
	mining.won = 2
	mining.lost = 1
	mining.items_dug = 7
	mining.hits[&"pickaxe"] = 30
	mining.hits[&"mace"] = 9
	await _world.run_script(
		(
			"var m = mining\n"
			+ "set_gv(1, m.nb_game_launched * 1000 + m.nb_game_success * 100"
			+ " + m.nb_game_failed * 10 + m.nb_items_dug)\n"
			+ "set_gv(2, m.nb_pickaxe_hit * 100 + m.nb_mace_hit + m.nb_dynamite_hit)\n"
			+ "m.hard_mode = true\n"
			+ "m.dynamite_unlocked = true\n"
			+ "m.first_time = false"
		)
	)
	assert_int(int(_world.story.value(&"variable_1"))).is_equal(4217)
	assert_int(int(_world.story.value(&"variable_2"))).is_equal(3009)
	assert_bool(mining.hard_mode).is_true()
	assert_bool(mining.dynamite_unlocked).is_true()
	assert_bool(_world.holds("mining.dynamite_unlocked", null)).is_true()
