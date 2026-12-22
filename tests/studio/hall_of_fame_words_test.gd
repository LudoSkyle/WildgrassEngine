extends GdUnitTestSuite

# Studio's words for the Hall of Fame (feature 52): `open_hall_of_fame` and
# `hall_of_fame`, a victory registered and shown, its music as the
# reference's, then two frames.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const SCENE := "res://addons/wildgrass/hall_of_fame/hall_of_fame_screen.tscn"

var _world: World
var _audio: Recorder


## The audio, the music asked of it recorded.
class Recorder:
	extends WgAudioService
	var played: Array[String] = []

	func play(role: StringName) -> void:
		played.append("play %s" % role)

	func play_music(sound_name: StringName, _volume := 1.0, _pitch := 1.0) -> void:
		played.append("music %s" % sound_name)


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_world.screens.register(&"hall_of_fame", SCENE)
	_audio = Recorder.new(
		_world.paths, _world.logger, _world.services.config, _world.species, _world.root
	)
	_world.services.audio = _audio


func after_test() -> void:
	StudioWords.remove()
	_world.root.free()
	_world.cleanup()


## Runs `source` as a list would, without waiting; `[true]` in `ended`
## once done.
func _start(source: String, ended: Array) -> _Run:
	var run := _Run.new(_world.events)
	run.setup([] as Array[WgEventCommand], _world.event_at(Vector2i(5, 5), 3))
	var running := func() -> void:
		await run.run_script(source)
		ended.append(true)
	running.call()
	return run


func test_hall_of_fame_registers_a_league_victory_shows_it_then_waits_two_frames() -> void:
	var ended := []
	var run := _start("await hall_of_fame()", ended)
	var fame := _world.services.hall_of_fame
	assert_int(fame.count(&"league")).is_equal(1)
	var screen := _world.screens.top() as WgHallOfFameScreen
	assert_object(screen).is_not_null()
	assert_object(screen.entry).is_same(fame.last())
	assert_array(_audio.played).is_equal(["play hall_of_fame"])
	assert_array(ended).is_empty()
	screen.close()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_array(ended).is_equal([true])
	assert_float(run.wait_left).is_equal_approx(2.0 / 60.0, 0.0001)


func test_open_hall_of_fame_takes_its_music_and_how_it_was_won() -> void:
	for row: Array in [
		['open_hall_of_fame("audio/bgm/Victory-Road", &"title_defense")', ["music Victory-Road"]],
		['open_hall_of_fame("", "title_defense")', []],
		["open_hall_of_fame()", ["play hall_of_fame"]],
	]:
		_audio.played.clear()
		var ended := []
		_start("await " + row[0], ended)
		assert_array(_audio.played).is_equal(row[1])
		(_world.screens.top() as WgHallOfFameScreen).close()
		await get_tree().process_frame
		await get_tree().process_frame
		assert_array(ended).is_equal([true])
	var fame := _world.services.hall_of_fame
	assert_int(fame.count(&"title_defense")).is_equal(2)
	assert_int(fame.count(&"league")).is_equal(1)


func test_without_screens_it_is_said_not_handled_and_goes_on() -> void:
	_world.events.walkers.screens = null
	var warned: Array[String] = []
	_world.logger.logged.connect(
		func(_level: int, _channel: StringName, message: String) -> void: warned.append(message)
	)
	var ended := []
	_start("await hall_of_fame()", ended)
	await get_tree().process_frame
	assert_array(ended).is_equal([true])
	assert_int(_world.services.hall_of_fame.count()).is_equal(0)
	(
		assert_bool(warned.any(func(line: String) -> bool: return line.contains("Hall of Fame")))
		. is_true()
	)
