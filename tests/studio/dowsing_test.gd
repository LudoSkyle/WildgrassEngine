extends GdUnitTestSuite

# The dowsing machine (`gp.search_item`, common event 19 of the sample), as
# the reference's: the first invisible event within 10 columns and 7 rows,
# by number, the sound and the player turned toward it.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const EventsTest := preload("res://tests/studio/events_test.gd")
const StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")

var _world: World
var _audio: FakeAudio


func before_test() -> void:
	_world = World.new(self)
	_audio = FakeAudio.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.events.audio = _audio
	_world.player.facing = Vector2i.UP


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## An event numbered `number` named `title` at `offset` from the player.
func _hidden(offset: Vector2i, number: int, title := "invisible_Item") -> WgEvent:
	var event := _world.event_at(_world.player.cell + offset, number)
	event.title = title
	return event


func _search() -> bool:
	_world.story.clear_flag(&"switch_3")
	await _world.run_script("set_gs(3, gp.search_item())")
	return _world.story.has(&"switch_3")


func test_an_invisible_event_10_columns_or_7_rows_away_is_found_not_11_or_8() -> void:
	for row: Array in [
		[Vector2i(10, 0), true, Vector2i.RIGHT],
		[Vector2i(11, 0), false, Vector2i.UP],
		[Vector2i(-10, 0), true, Vector2i.LEFT],
		[Vector2i(-11, 0), false, Vector2i.UP],
		[Vector2i(0, 7), true, Vector2i.DOWN],
		[Vector2i(0, 8), false, Vector2i.UP],
		[Vector2i(0, -7), true, Vector2i.UP],
		[Vector2i(0, -8), false, Vector2i.UP],
		[Vector2i(10, -7), true, Vector2i.RIGHT],
	]:
		var event := _hidden(row[0], 4)
		_world.player.facing = Vector2i.UP
		_audio.played.clear()
		assert_bool(await _search()).override_failure_message(str(row)).is_equal(row[1])
		assert_that(_world.player.facing).override_failure_message(str(row)).is_equal(row[2])
		assert_array(_audio.played).is_equal(["dowsing"] if row[1] else [])
		event.free()


func test_the_player_turns_toward_it_along_its_further_axis_the_rows_on_a_tie() -> void:
	var event := _hidden(Vector2i(-3, 2), 4)
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.LEFT)
	event.position = _world.tiles.center_of(_world.player.cell + Vector2i(3, 3))
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.DOWN)
	event.position = _world.tiles.center_of(_world.player.cell + Vector2i(-2, -2))
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.UP)
	# On the player's own cell: found, the player as it was.
	event.position = _world.tiles.center_of(_world.player.cell)
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.UP)
	assert_array(_world.logged_lines("is not up, down")).is_empty()


func test_the_lowest_number_in_reach_is_the_one_found_not_the_nearest() -> void:
	_hidden(Vector2i(0, 5), 3)
	_hidden(Vector2i(-1, 0), 7)
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.DOWN)
	assert_array(_audio.played).is_equal(["dowsing"])


func test_only_an_invisible_event_is_found_obj_invisible_or_tagged() -> void:
	var seen := _hidden(Vector2i(2, 0), 2, "Item")
	assert_bool(await _search()).is_false()
	_hidden(Vector2i(0, 3), 5, "OBJ_INVISIBLE")
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.DOWN)
	seen.title = "a invisible_coins"
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.RIGHT)


func test_one_deleted_for_good_is_not_found_one_erased_for_now_is() -> void:
	var picked := _hidden(Vector2i(1, 0), 2)
	_world.events.erase_forever(picked)
	assert_bool(await _search()).is_false()
	assert_array(_audio.played).is_empty()
	var erased := _hidden(Vector2i(0, 1), 3)
	erased.erased = true
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.DOWN)


func test_with_no_events_nothing_is_found() -> void:
	_hidden(Vector2i(1, 0), 2)
	assert_bool(StudioCharacter.new(_world.player, null).search_item()).is_false()
	assert_array(_audio.played).is_empty()


func test_the_condition_holds_when_one_is_found() -> void:
	var asking := _world.event_at(Vector2i(1, 1), 1)
	assert_bool(_world.holds("gp.search_item()", asking)).is_false()
	_hidden(Vector2i(0, -7), 2, "OBJ_INVISIBLE")
	assert_bool(_world.holds("gp.search_item()", asking)).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.UP)
	assert_array(_audio.played).is_equal(["dowsing"])


func test_the_import_makes_obj_invisible_or_invisible_in_its_name_faced_never_a_blocker() -> void:
	var reader := StudioEvents.new("")
	var read: Array = []
	for name: String in ["OBJ_INVISIBLE", "invisible_coins", "OBJ_INVISIBLE2", "Coins"]:
		var made := reader.build_event(EventsTest.event([EventsTest.page([])], name), 16)
		read.append([made.faced, made.invisible_blocker])
		made.free()
	assert_array(read).is_equal([[true, false], [true, false], [false, false], [false, false]])


func test_one_under_the_player_is_found_and_the_player_keeps_its_way() -> void:
	_hidden(Vector2i.ZERO, 1)
	assert_bool(await _search()).is_true()
	assert_that(_world.player.facing).is_equal(Vector2i.UP)
	assert_array(_audio.played).is_equal(["dowsing"])


class FakeAudio:
	extends WgAudioService
	var played: Array = []

	func play(role: StringName) -> void:
		played.append(String(role))
