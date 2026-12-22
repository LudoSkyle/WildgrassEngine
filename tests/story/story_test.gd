extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _changes: Array[String] = []


func before_test() -> void:
	_world = World.new(self)
	_changes = []
	_world.story.changed.connect(
		func(changed_name: StringName) -> void: _changes.append(str(changed_name))
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_flags_are_set_and_cleared_each_change_announced_once() -> void:
	var story := _world.story
	story.set_flag(&"bell_told")
	story.set_flag(&"bell_told")
	assert_bool(story.has(&"bell_told")).is_true()
	story.clear_flag(&"bell_told")
	story.clear_flag(&"bell_told")
	assert_bool(story.has(&"bell_told")).is_false()
	assert_array(_changes).is_equal(["bell_told", "bell_told"])


func test_values_are_numbers_or_texts_apart_from_flags() -> void:
	var story := _world.story
	assert_int(story.value(&"badges")).is_equal(0)
	story.set_value(&"badges", 3)
	story.set_value(&"badges", 3)
	story.set_value(&"rival", &"Gary")
	story.set_value(&"badges", "3")
	assert_str(story.value(&"badges")).is_equal("3")
	assert_str(story.value(&"rival")).is_equal("Gary")
	story.set_value(&"rival", Vector2.ONE)
	story.set_flag(&"rival")
	assert_str(story.value(&"rival")).is_equal("Gary")
	story.set_value(&"rival", null)
	assert_bool(story.has_value(&"rival")).is_false()
	assert_bool(story.has(&"rival")).is_true()
	assert_array(_changes).is_equal(["badges", "rival", "badges", "rival", "rival"])
	assert_array(_world.logged).is_equal(
		["ERROR rival: a value is a number or a text, got Vector2"]
	)


func test_a_local_flag_names_the_node_on_its_own_map_shown_as_a_neighbour_too() -> void:
	var build := MapBuilder.new(_world.sandbox)
	for map_id: String in ["route", "island"]:
		var map := build.map(StringName(map_id))
		map.size = Vector2i(10, 8)
		var ball := Node2D.new()
		ball.name = "Ball"
		map.entities_node().add_child(ball)
		MapBuilder.spawn(map, "Spawn", Vector2(8, 8))
		MapBuilder.link(
			map,
			WgMapLink.Side.SOUTH if map_id == "route" else WgMapLink.Side.NORTH,
			&"island" if map_id == "route" else &"route",
			0
		)
		build.save(map_id, map)
	var traveller := Node2D.new()
	_world.maps.traveller = traveller
	await _world.maps.go_to(&"route", &"Spawn")
	var island: WgMap = _world.maps.neighbours[0]
	var here := _world.maps.current.get_node("Entities/Ball")
	var there := island.get_node("Entities/Ball")
	assert_str(_world.story.local(here, &"taken")).is_equal("route/Entities/Ball:taken")
	assert_str(_world.story.local(there, &"taken")).is_equal("island/Entities/Ball:taken")


func test_a_local_flag_of_a_map_not_loaded_is_the_one_its_node_reads_there() -> void:
	var story := _world.story
	story.set_flag(WgStoryService.local_on(&"route", "Entities/Ball", &"taken"))
	var build := MapBuilder.new(_world.sandbox)
	var built := build.map(&"route")
	var ball := Node2D.new()
	ball.name = "Ball"
	built.entities_node().add_child(ball)
	MapBuilder.spawn(built, "Spawn", Vector2(8, 8))
	build.save("route", built)
	_world.maps.traveller = Node2D.new()
	await _world.maps.go_to(&"route", &"Spawn")
	var shown := _world.maps.current.get_node("Entities/Ball")
	assert_bool(story.check("local:taken", shown)).is_true()
	assert_bool(story.check("local:given", shown)).is_false()


func test_a_condition_holds_when_every_term_does() -> void:
	var story := _world.story
	story.set_flag(&"bell_told")
	story.set_value(&"badges", 3)
	story.set_value(&"rival", "Gary")
	assert_bool(story.check("")).is_true()
	assert_bool(story.check("bell_told")).is_true()
	assert_bool(story.check("!bell_told")).is_false()
	assert_bool(story.check("bell_told, !bell_hung")).is_true()
	assert_bool(story.check("bell_told, bell_hung")).is_false()
	for passing: String in [
		"badges >= 3",
		"badges>2",
		"badges = 3",
		"badges != 4",
		"badges < 3.5",
		"badges <= 3",
		"rival = Gary",
		"rival != Blue",
		"!badges > 3"
	]:
		assert_bool(story.check(passing)).override_failure_message(passing).is_true()
	for unset: String in ["steps = 0", "steps <= 0", "steps != 1", "steps < 1"]:
		assert_bool(story.check(unset)).override_failure_message(unset).is_true()
	for failing: String in ["badges > 3", "badges < 3", "rival = Blue", "rival > 1", "steps > 0"]:
		assert_bool(story.check(failing)).override_failure_message(failing).is_false()


func test_alternatives_hold_if_one_does_each_with_its_own_denial() -> void:
	var story := _world.story
	story.set_flag(&"bike")
	story.set_value(&"badges", 3)
	for passing: String in [
		"bike|cave",
		"cave|bike",
		"cave|!surfing",
		"!bike|badges >= 3",
		"bike|cave, !surfing",
		" cave | bike ",
		"bike|"
	]:
		assert_bool(story.check(passing)).override_failure_message(passing).is_true()
	for failing: String in ["cave|surfing", "!bike|cave", "bike|cave, surfing", "|"]:
		assert_bool(story.check(failing)).override_failure_message(failing).is_false()
	assert_array(_world.logged).is_empty()


func test_faces_reads_the_tile_data_of_the_cell_the_player_faces() -> void:
	_world.map({Vector2i(5, 4): T.WATER, Vector2i(6, 5): T.GRASS}, Vector2i(12, 12))
	var story := _world.story
	assert_bool(story.check("faces:water")).override_failure_message("no player").is_false()
	var player := _world.walker(Vector2i(5, 5))
	_world.maps.traveller = player
	player.facing = Vector2i.UP
	for passing: String in [
		"faces:water",
		"faces:water=true",
		"!faces:grass",
		"faces:grass|faces:water",
		"!faces:encounter"
	]:
		assert_bool(story.check(passing)).override_failure_message(passing).is_true()
	player.facing = Vector2i.RIGHT
	for passing: String in [
		"faces:encounter=grass", "faces:grass", "!faces:water", "faces:water=false"
	]:
		assert_bool(story.check(passing)).override_failure_message(passing).is_true()
	for failing: String in [
		"faces:encounter=cave", "faces:water=true", "faces:nothing", "faces:nothing=1"
	]:
		assert_bool(story.check(failing)).override_failure_message(failing).is_false()
	player.facing = Vector2i.LEFT
	assert_bool(story.check("faces:water|faces:grass|faces:encounter")).is_false()


func test_on_reads_the_tile_data_of_the_cell_the_player_stands_on() -> void:
	_world.map({Vector2i(5, 5): T.WATER, Vector2i(6, 5): T.GRASS}, Vector2i(12, 12))
	var story := _world.story
	assert_bool(story.check("on:water")).override_failure_message("no player").is_false()
	var player := _world.walker(Vector2i(5, 5))
	_world.maps.traveller = player
	player.facing = Vector2i.RIGHT
	for passing: String in ["on:water", "on:water=true", "!on:grass", "!on:encounter"]:
		assert_bool(story.check(passing)).override_failure_message(passing).is_true()
	player.place_at(Vector2i(6, 5), player.level, Vector2i.LEFT)
	for passing: String in ["on:encounter=grass", "on:grass", "!on:water"]:
		assert_bool(story.check(passing)).override_failure_message(passing).is_true()
	for failing: String in ["on:encounter=cave", "on:water=true", "on:nothing"]:
		assert_bool(story.check(failing)).override_failure_message(failing).is_false()


func test_local_and_game_terms() -> void:
	var map := _world.map()
	var ball := Node2D.new()
	ball.name = "Ball"
	map.entities_node().add_child(ball)
	var story := _world.story
	story.set_flag(story.local(ball, &"taken"))
	assert_bool(story.check("local:taken", ball)).is_true()
	assert_bool(story.check("local:taken")).is_false()
	_world.hooks.add(
		&"story_term",
		&"bag",
		func(read: Variant, term: String, _node: Node) -> Variant:
			return term == "has:potion" if term.begins_with("has:") else read
	)
	assert_bool(story.check("has:potion")).is_true()
	assert_bool(story.check("has:ball")).is_false()
	assert_bool(story.check("odd term")).is_false()
	assert_bool(story.check("odd term")).is_false()
	(
		assert_array(_world.logged)
		. is_equal(
			[
				"WARN local:taken: no node for a local flag",
				"WARN nobody reads the condition term 'odd term'",
			]
		)
	)


func test_a_restored_value_of_another_kind_is_logged_and_dropped_the_rest_kept() -> void:
	var story := _world.story
	story.restore({"flags": ["bell_told"], "values": {"badges": 3, "bad": [1], "rival": "Gary"}})
	assert_int(story.value(&"badges")).is_equal(3)
	assert_str(story.value(&"rival")).is_equal("Gary")
	assert_bool(story.has_value(&"bad")).is_false()
	assert_bool(story.has(&"bell_told")).is_true()
	assert_array(_world.logged).is_equal(["ERROR bad: a value is a number or a text"])


func test_the_state_goes_through_json_and_back() -> void:
	var story := _world.story
	story.set_flag(&"bell_told")
	story.set_value(&"badges", 3)
	story.set_value(&"rival", "Gary")
	var saved: Variant = JSON.parse_string(JSON.stringify(story.state()))
	var restored := [0]
	story.restored.connect(func() -> void: restored[0] += 1)
	story.reset()
	assert_bool(story.has(&"bell_told")).is_false()
	_changes.clear()
	story.restore(saved)
	assert_bool(story.has(&"bell_told")).is_true()
	assert_bool(story.check("badges = 3, rival = Gary")).is_true()
	assert_int(restored[0]).is_equal(2)
	assert_array(_changes).is_empty()


func test_a_value_shows_in_texts_unless_a_text_value_has_its_name() -> void:
	_world.story.set_value(&"badges", 3)
	assert_str(_world.texts.format("{badges} badges, {steps} steps")).is_equal(
		"3 badges, {steps} steps"
	)
	_world.texts.set_value(&"badges", "eight")
	assert_str(_world.texts.format("{badges}")).is_equal("eight")


func test_value_in_a_text_gives_the_story_s_value_and_0_when_unset() -> void:
	_world.story.set_value(&"badges", 3)
	_world.texts.set_value(&"badges", "eight")
	assert_str(_world.texts.format("{value:badges} badges, {value:steps} steps")).is_equal(
		"3 badges, 0 steps"
	)
	# Its own words while unset.
	_world.story.set_value(&"rival", "Al")
	assert_str(_world.texts.format("{value:rival,Blue}, {value:guide,Oak, the old}")).is_equal(
		"Al, Oak, the old"
	)


func test_a_map_term_holds_on_that_map_only() -> void:
	var story := _world.story
	_world.maps.current_id = &"route"
	(
		assert_array([story.check("map:route"), story.check("map:cave"), story.check("!map:cave")])
		. is_equal([true, false, true])
	)
	_world.maps.current_id = &""
	assert_array([story.check("map:route"), story.check("map:")]).is_equal([false, false])
	# A game's reading of the term comes first; another term is not the maps'.
	_world.hooks.add(
		&"story_term",
		&"game",
		func(read: Variant, term: String, _node: Node) -> Variant:
			return true if term == "map:secret" else read,
		-10
	)
	assert_bool(story.check("map:secret")).is_true()
	assert_bool(story.check("mark:x")).is_false()
	assert_array(_world.logged).contains(["WARN nobody reads the condition term 'mark:x'"])


func test_a_held_flag_reads_and_writes_what_its_keeper_keeps() -> void:
	var story := _world.story
	var keeper := Keeper.new()
	story.hold_flag(&"girl", keeper.is_on, keeper.turn)
	keeper.on = true
	assert_array([story.has(&"girl"), story.check("girl"), story.check("!girl")]).is_equal(
		[true, true, false]
	)
	assert_array(_changes).is_empty()
	story.clear_flag(&"girl")
	story.clear_flag(&"girl")
	assert_bool(keeper.on).is_false()
	story.set_flag(&"girl")
	story.set_flag(&"girl")
	assert_bool(keeper.on).is_true()
	assert_array(_changes).is_equal(["girl", "girl"])
	assert_int(keeper.writes).is_equal(2)


func test_a_held_flag_is_neither_saved_nor_restored_and_is_released_off() -> void:
	var story := _world.story
	var keeper := Keeper.new()
	story.set_flag(&"girl")
	story.hold_flag(&"girl", keeper.is_on, keeper.turn)
	assert_array([story.has(&"girl"), story.state()["flags"]]).is_equal([false, []])
	story.restore({"flags": ["girl", "bell_told"]})
	assert_array([story.has(&"girl"), keeper.on, story.has(&"bell_told")]).is_equal(
		[false, false, true]
	)
	keeper.on = true
	assert_array(story.state()["flags"]).is_equal(["bell_told"])
	story.release_flag(&"girl")
	assert_bool(story.has(&"girl")).is_false()
	story.set_flag(&"girl")
	assert_array([story.has(&"girl"), keeper.writes]).is_equal([true, 0])


## A service that keeps a flag of its own.
class Keeper:
	extends RefCounted
	var on := false
	var writes := 0

	func is_on() -> bool:
		return on

	func turn(value: bool) -> void:
		on = value
		writes += 1
