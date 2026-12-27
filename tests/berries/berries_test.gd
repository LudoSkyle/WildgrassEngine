extends GdUnitTestSuite

# Berry trees (feature 28): their stages on the game's minutes, watering
# once a stage, the yield, taking into the bag, the save, their look on the
# map and the watering can used from the bag.

const World := preload("res://tests/support/walking_world.gd")
const Events := preload("res://tests/events/events_test.gd")
const SortTest := preload("res://tests/bag/bag_screen_sort_test.gd")

const MAP := &"garden"

var _world: World
var _player: WgWalker
var _sheets: Dictionary[String, Texture2D] = {}
var _berries: WgBerriesService


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.write_json("config/daytime.json", {"source": "game"})
	_world.sandbox.write_json(
		"config/berries.json",
		{"planted_sheet": "res://planted.png", "sheets": "res://berry_{number}_{id}.png"}
	)
	_world.sandbox.write_json(
		"config/bag.json",
		{
			"max_count": 10,
			"pockets": [{"id": "items", "name": "Items"}, {"id": "berries", "name": "Berries"}]
		}
	)
	var map := _world.map({}, Vector2i(12, 12))
	_world.maps._ids[map] = MAP
	_world.maps.current_id = MAP
	_player = _world.walker(Vector2i(5, 6), WgPlayerInput.new())
	_player.facing = Vector2i.UP
	_world.maps.traveller = _player
	_berry(&"oran_berry", 155, 16.0, 7.0, 2, 5)
	var can := WgItem.new()
	can.id = &"sprayduck"
	can.kind = &"watering_can"
	can.pocket = &"items"
	can.usable = true
	can.consumed = false
	_world.items.register(can)
	var stone := WgItem.new()
	stone.id = &"stone"
	stone.pocket = &"items"
	_world.items.register(stone)
	_berries = _world.berries
	_sheets.clear()
	_berries.texture_of = func(path: String) -> Texture2D: return _sheet(path)
	_world.daytime.forced_minutes = 1000.0


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _berry(
	id: StringName, number: int, growth: float, drain: float, low: int, high: int
) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.pocket = &"berries"
	item.stacks = true
	item.data = {
		"number": number,
		"berry": {"growth_hours": growth, "drain_hours": drain, "min_yield": low, "max_yield": high}
	}
	_world.items.register(item)
	return item


## A sheet per path, made once; "res://missing.png" has none.
func _sheet(path: String) -> Texture2D:
	if path.contains("missing"):
		return null
	if not _sheets.has(path):
		_sheets[path] = ImageTexture.create_from_image(
			Image.create(64, 64, false, Image.FORMAT_RGBA8)
		)
	return _sheets[path]


## The game `minutes` later.
func _later(minutes: float) -> void:
	_world.daytime.forced_minutes += minutes


func _tree_event(cell: Vector2i, number := 1) -> WgEvent:
	var event := WgEvent.new()
	event.name = "Event%d" % number
	event.event_id = number
	event.walkers = _world.walkers
	event.position = _world.tiles.center_of(cell)
	event.pages = [Events.page()]
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	event.add_child(sprite)
	_world.maps.current.entities_node().add_child(event)
	event.set_process(false)
	_world.events.refresh(event)
	return event


func _shown(event: WgEvent) -> Array:
	var sprite := event.get_node("Sprite") as WgCharacterSprite
	return [sprite.sheet, event.facing, sprite.visible, event.through]


func test_a_tree_grows_a_stage_each_quarter_of_its_growth_from_the_stage_it_was_set_at() -> void:
	assert_int(_berries.stage(MAP, "Event1")).is_equal(-1)
	assert_bool(_berries.plant(MAP, "Event1", &"oran_berry")).is_true()
	assert_str(_berries.berry(MAP, "Event1")).is_equal("oran_berry")
	# 16 hours of growth: 240 minutes a stage.
	var stages := []
	for minutes: float in [0.0, 239.0, 1.0, 240.0, 240.0, 240.0, 10000.0]:
		_later(minutes)
		stages.append(_berries.stage(MAP, "Event1"))
	assert_array(stages).is_equal([0, 0, 1, 2, 3, 4, 4])
	# Set at a stage, it grows from there: the reference's would stay.
	_berries.set_tree(MAP, "Event2", &"oran_berry", 3)
	assert_int(_berries.stage(MAP, "Event2")).is_equal(3)
	_later(240.0)
	assert_int(_berries.stage(MAP, "Event2")).is_equal(4)
	assert_int(_berries.stage(&"elsewhere", "Event2")).is_equal(-1)
	# Set grown by default; the clock going back does not take a stage away.
	_berries.set_tree(MAP, "Event3", &"oran_berry")
	_later(-500.0)
	assert_array([_berries.stage(MAP, "Event3"), _berries.stage(MAP, "Event1")]).is_equal([4, 4])
	_berries.plant(MAP, "Event4", &"oran_berry")
	_later(-100.0)
	assert_int(_berries.stage(MAP, "Event4")).is_equal(0)


func test_what_is_not_a_berry_is_not_planted_and_said() -> void:
	assert_bool(_berries.plant(MAP, "Event1", &"stone")).is_false()
	assert_bool(_berries.set_tree(MAP, "Event1", &"nothing", 2)).is_false()
	assert_int(_berries.stage(MAP, "Event1")).is_equal(-1)
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("is not a berry"))
		)
		. is_equal(
			[
				"WARN stone is not a berry: nothing planted on Event1 of garden",
				"WARN nothing is not a berry: nothing planted on Event1 of garden"
			]
		)
	)


func test_a_berry_with_no_growth_is_grown_at_once() -> void:
	_berry(&"quick", 1, 0.0, 0.0, 1, 1)
	_berries.plant(MAP, "Event1", &"quick")
	assert_int(_berries.stage(MAP, "Event1")).is_equal(4)


func test_watering_makes_it_damp_until_its_drain_time_and_counts_once_a_stage() -> void:
	assert_bool(_berries.is_dry(MAP, "Event1")).is_false()
	assert_bool(_berries.water(MAP, "Event1")).is_false()
	_berries.plant(MAP, "Event1", &"oran_berry")
	assert_bool(_berries.is_dry(MAP, "Event1")).is_true()
	assert_bool(_berries.water(MAP, "Event1")).is_true()
	assert_bool(_berries.is_dry(MAP, "Event1")).is_false()
	assert_bool(_berries.water(MAP, "Event1")).is_false()
	# Drain rate 7 hours: dry again after 420 minutes, a stage later.
	_later(419.0)
	assert_bool(_berries.is_dry(MAP, "Event1")).is_false()
	_later(1.0)
	assert_bool(_berries.is_dry(MAP, "Event1")).is_true()
	assert_int(_berries.stage(MAP, "Event1")).is_equal(1)
	# The yield: 2, plus a quarter of 3 for each stage watered.
	assert_int(_berries.yield_of(MAP, "Event1")).is_equal(2)
	_berries.water(MAP, "Event1")
	assert_int(_berries.yield_of(MAP, "Event1")).is_equal(3)
	# Dry again on the same stage: watered, not counted twice.
	_later(10.0)
	_world.daytime.forced_minutes = _world.daytime.forced_minutes
	assert_int(_berries.stage(MAP, "Event1")).is_equal(1)
	_later(420.0)
	assert_int(_berries.stage(MAP, "Event1")).is_equal(3)
	_berries.water(MAP, "Event1")
	assert_int(_berries.yield_of(MAP, "Event1")).is_equal(4)
	# A grown tree is not watered.
	_later(240.0)
	_later(420.0)
	assert_bool(_berries.water(MAP, "Event1")).is_false()
	assert_int(_berries.yield_of(MAP, "Event1")).is_equal(4)


func test_watered_every_stage_it_gives_its_most_never_more() -> void:
	# Dry again as each stage ends.
	_berry(&"wet_berry", 2, 16.0, 4.0, 2, 5)
	_berries.plant(MAP, "Event1", &"wet_berry")
	for stage in 4:
		(
			assert_bool(_berries.water(MAP, "Event1"))
			. override_failure_message("stage %d" % stage)
			. is_true()
		)
		_later(240.0)
	assert_int(_berries.stage(MAP, "Event1")).is_equal(4)
	assert_int(_berries.yield_of(MAP, "Event1")).is_equal(5)
	assert_int(_berries.yield_of(MAP, "Event2")).is_equal(0)


func test_watered_again_on_the_same_stage_it_counts_once_and_a_new_soil_is_dry() -> void:
	_world.daytime.forced_minutes = 10.0
	_berry(&"thirsty_berry", 3, 16.0, 1.0, 2, 6)
	_berries.plant(MAP, "Event1", &"thirsty_berry")
	assert_bool(_berries.is_dry(MAP, "Event1")).is_true()
	_berries.water(MAP, "Event1")
	_later(60.0)
	assert_bool(_berries.water(MAP, "Event1")).is_true()
	assert_int(_berries.stage(MAP, "Event1")).is_equal(0)
	assert_int(_berries.yield_of(MAP, "Event1")).is_equal(3)
	# A save that says more stages than there are gives the most, no more.
	_berries.restore(
		{
			"trees":
			{
				"garden":
				{
					"Event1":
					{"berry": "thirsty_berry", "stage": 4, "at": 0.0, "watered": [0, 1, 2, 3, 3, 5]}
				}
			}
		}
	)
	assert_int(_berries.yield_of(MAP, "Event1")).is_equal(6)


func test_a_grown_tree_s_berries_go_to_the_bag_and_the_soil_is_left() -> void:
	var told := []
	_berries.changed.connect(
		func(map_id: StringName, place: String) -> void: told.append([map_id, place])
	)
	var given := []
	_world.bag.given.connect(func(id: StringName, count: int) -> void: given.append([id, count]))
	_berries.plant(MAP, "Event1", &"oran_berry")
	assert_int(_berries.take(MAP, "Event1")).is_equal(0)
	_later(960.0)
	assert_int(_berries.take(MAP, "Event1")).is_equal(2)
	assert_int(_world.bag.count(&"oran_berry")).is_equal(2)
	# Put in the bag silently: the script that harvests says it and plays its jingle.
	assert_array(given).is_empty()
	# The soil left: no tree, neither dry nor giving.
	(
		assert_array(
			[
				_berries.stage(MAP, "Event1"),
				_berries.is_dry(MAP, "Event1"),
				_berries.yield_of(MAP, "Event1"),
				_berries.water(MAP, "Event1")
			]
		)
		. is_equal([-1, false, 0, false])
	)
	assert_int(_berries.take(MAP, "Event1")).is_equal(0)
	assert_array(told).is_equal([[MAP, "Event1"], [MAP, "Event1"]])


func test_a_bag_that_cannot_hold_them_all_takes_none_and_the_tree_stays() -> void:
	_world.bag.add(&"oran_berry", 9)
	_berries.set_tree(MAP, "Event1", &"oran_berry")
	assert_int(_berries.take(MAP, "Event1")).is_equal(-1)
	assert_int(_world.bag.count(&"oran_berry")).is_equal(9)
	assert_int(_berries.stage(MAP, "Event1")).is_equal(4)


func test_every_tree_is_saved_restored_and_a_new_game_has_none() -> void:
	_berries.plant(MAP, "Event1", &"oran_berry")
	_berries.water(MAP, "Event1")
	_later(300.0)
	_berries.set_tree(&"other", "Event7", &"oran_berry", 2)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_berries.state()))
	_berries.reset()
	assert_int(_berries.stage(MAP, "Event1")).is_equal(-1)
	_berries.restore(saved)
	(
		assert_array(
			[
				_berries.stage(MAP, "Event1"),
				_berries.stage(&"other", "Event7"),
				_berries.is_dry(MAP, "Event1"),
				_berries.state()["trees"]["garden"]["Event1"]["watered"] as Array
			]
		)
		. is_equal([1, 2, false, [0]])
	)
	_berries.restore(
		{"trees": {"garden": {"Event2": {"stage": 2}, "Event3": "nonsense"}, "nowhere": 3}}
	)
	(
		assert_array(
			[
				_berries.stage(MAP, "Event1"),
				_berries.stage(MAP, "Event2"),
				_berries.stage(MAP, "Event3")
			]
		)
		. is_equal([-1, -1, -1])
	)
	assert_dict(_berries.state()).is_equal({"trees": {}})
	# A harvest's soil is kept.
	_berries.set_tree(MAP, "Event1", &"oran_berry")
	_berries.take(MAP, "Event1")
	saved = JSON.parse_string(JSON.stringify(_berries.state()))
	_berries.reset()
	_berries.restore(saved)
	(
		assert_array(
			[
				_berries.stage(MAP, "Event1"),
				_berries.berry(MAP, "Event1"),
				(_berries.state()["trees"] as Dictionary).has("garden")
			]
		)
		. is_equal([-1, &"", true])
	)


func test_a_tree_on_the_map_shows_its_stage_and_the_soil_its_page() -> void:
	var event := _tree_event(Vector2i(5, 5))
	var own: Array = _shown(event)
	_berries.plant(MAP, "Event1", &"oran_berry")
	assert_array(_shown(event)).is_equal([_sheet("res://planted.png"), Vector2i.DOWN, true, false])
	var rows := []
	for stage in 4:
		_later(240.0)
		_berries.advance(1.0)
		rows.append(_shown(event).slice(0, 2))
	var grown := _sheet("res://berry_155_oran_berry.png")
	assert_array(rows).is_equal(
		[
			[grown, Vector2i.DOWN],
			[grown, Vector2i.LEFT],
			[grown, Vector2i.RIGHT],
			[grown, Vector2i.UP]
		]
	)
	# The look stays over the page when the page is shown again.
	_world.events.refresh(event)
	event.apply_page(event.page)
	assert_array(_shown(event).slice(0, 2)).is_equal([grown, Vector2i.UP])
	# Taken, its soil is shown: nothing, solid, faced as the tree was.
	_berries.take(MAP, "Event1")
	assert_array(_shown(event)).is_equal([null, Vector2i.DOWN, false, false])
	assert_bool(event.is_stepped_on()).is_false()
	# A place with no tree shows its page.
	var bare := _tree_event(Vector2i(8, 5), 3)
	bare.set_look(grown, Vector2i.UP)
	_world.maps.map_changed.emit(_world.maps.current)
	assert_array(_shown(bare)).is_equal(own)


func test_a_tree_set_before_its_map_is_shown_shows_as_the_map_comes() -> void:
	_berries.set_tree(MAP, "Event1", &"oran_berry")
	var event := _tree_event(Vector2i(5, 5))
	assert_object(_shown(event)[0]).is_null()
	_world.maps.map_changed.emit(_world.maps.current)
	assert_object(_shown(event)[0]).is_same(_sheet("res://berry_155_oran_berry.png"))


func test_the_trees_shown_are_looked_at_once_a_second() -> void:
	var event := _tree_event(Vector2i(5, 5))
	_berries.plant(MAP, "Event1", &"oran_berry")
	_later(240.0)
	_berries.advance(0.5)
	assert_object(_shown(event)[0]).is_same(_sheet("res://planted.png"))
	_berries.advance(0.5)
	assert_object(_shown(event)[0]).is_same(_sheet("res://berry_155_oran_berry.png"))


func test_trees_that_grow_in_the_same_second_all_change_their_look() -> void:
	var events: Array[WgEvent] = []
	for number: int in [1, 2, 3]:
		events.append(_tree_event(Vector2i(3 + 2 * number, 5), number))
		_berries.plant(MAP, "Event%d" % number, &"oran_berry")
	_later(240.0)
	_berries.advance(1.0)
	var grown := _sheet("res://berry_155_oran_berry.png")
	for event: WgEvent in events:
		assert_object(_shown(event)[0]).is_same(grown)


func test_a_tree_gone_with_its_map_is_passed_over_and_the_others_still_grow() -> void:
	var gone := _tree_event(Vector2i(5, 5))
	var kept := _tree_event(Vector2i(7, 5), 2)
	_berries.plant(MAP, "Event1", &"oran_berry")
	_berries.plant(MAP, "Event2", &"oran_berry")
	gone.free()
	_later(240.0)
	_berries.advance(1.0)
	assert_object(_shown(kept)[0]).is_same(_sheet("res://berry_155_oran_berry.png"))


func test_a_map_shown_shows_its_trees_set_meanwhile_and_a_sheet_missing_is_said_once() -> void:
	var event := _tree_event(Vector2i(5, 5))
	var other := _tree_event(Vector2i(7, 5), 2)
	_berries.restore(
		{"trees": {"garden": {"Event1": {"berry": "oran_berry", "stage": 4, "at": 1000.0}}}}
	)
	assert_object(_shown(event)[0]).is_same(_sheet("res://berry_155_oran_berry.png"))
	assert_object(_shown(other)[0]).is_null()
	var config := _world.config.get_config(&"berries") as WgBerriesConfig
	config.planted_sheet = "res://missing.png"
	config.sheets = ""
	_berries.plant(MAP, "Event2", &"oran_berry")
	_berries.plant(MAP, "Event3", &"oran_berry")
	_world.maps.map_changed.emit(_world.maps.current)
	assert_array(_shown(other)).is_equal([null, Vector2i.DOWN, false, true])
	(
		assert_array(
			_world.logged.filter(func(line: String) -> bool: return line.contains("no sheet"))
		)
		. is_equal(["WARN no sheet res://missing.png"])
	)


func test_the_watering_can_waters_the_tree_faced_when_dry_asking_first() -> void:
	_tree_event(Vector2i(5, 5))
	_world.bag.add(&"sprayduck")
	_berries.plant(MAP, "Event1", &"oran_berry")
	var used := [null]
	var use := func() -> void: used[0] = await _world.bag.use(&"sprayduck")
	use.call()
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal(
		"The soil is dry... Would you like to water it?"
	)
	_press("ui_down")
	_press("ui_accept")
	await await_idle_frame()
	assert_bool(_berries.is_dry(MAP, "Event1")).is_true()
	use.call()
	_write()
	_press("ui_accept")
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal(
		"You watered the soil, and now it's nice and damp."
	)
	assert_bool(_berries.is_dry(MAP, "Event1")).is_false()
	_press("ui_accept")
	await await_idle_frame()
	# Damp: said; never used up.
	use.call()
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal(
		"The soil is damp. You don't have to water it."
	)
	_press("ui_accept")
	await await_idle_frame()
	assert_int(_world.bag.count(&"sprayduck")).is_equal(1)


func test_the_watering_can_does_nothing_facing_no_tree_that_grows() -> void:
	_tree_event(Vector2i(5, 5))
	_tree_event(Vector2i(6, 6), 2)
	_world.bag.add(&"sprayduck")
	_berries.set_tree(MAP, "Event1", &"oran_berry")
	_berries.plant(MAP, "Event2", &"oran_berry")
	for facing: Vector2i in [Vector2i.UP, Vector2i.LEFT]:
		_player.facing = facing
		_world.bag.use(&"sprayduck")
		_write()
		assert_str(_world.dialogue.box.shown_text()).is_equal("It won't have any effect.")
		_press("ui_accept")
		await await_idle_frame()
	_player.facing = Vector2i.RIGHT
	_player.place_at(Vector2i(5, 6))
	_world.bag.use(&"sprayduck")
	_write()
	assert_str(_world.dialogue.box.shown_text()).is_equal(
		"The soil is dry... Would you like to water it?"
	)


func test_the_bag_s_plant_mode_gives_back_a_berry_only() -> void:
	_world.bag.add(&"oran_berry")
	_world.bag.add(&"stone")
	var screen := _world.screens.open(&"bag", {"mode": &"plant", "pocket": &"items"}) as WgBagScreen
	var sounds := SortTest.Sounds.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	screen.audio = sounds
	var loud := [0]
	_world.screens.input_taken.connect(
		func(event: InputEvent) -> void: loud[0] += 0 if event.has_meta(&"quiet") else 1
	)
	# Not a berry: the buzzer alone, still open.
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_false()
	assert_array([sounds.played, loud[0]]).is_equal([[&"buzzer"], 0])
	_press("ui_right")
	_press("ui_accept")
	assert_bool(screen.is_closed()).is_true()
	assert_str(screen.result).is_equal("oran_berry")


func test_minutes_follow_the_game_s_own_time_or_the_player_s_clock() -> void:
	_world.daytime.forced_minutes = -1.0
	_world.daytime.reset()
	var start: float = _world.daytime.minutes()
	_world.daytime.advance(30.0)
	assert_float(_world.daytime.minutes() - start).is_equal_approx(30.0, 0.001)
	(_world.config.get_config(&"daytime") as WgDaytimeConfig).source = "real"
	assert_float(_world.daytime.minutes()).is_equal_approx(
		Time.get_unix_time_from_system() / 60.0, 0.1
	)


func test_with_the_player_s_clock_a_tree_grows_while_the_game_is_shut() -> void:
	_world.daytime.forced_minutes = -1.0
	(_world.config.get_config(&"daytime") as WgDaytimeConfig).source = "real"
	# Planted 4 hours ago by the clock, the game shut since: a stage of an
	# Oran Berry's 16 hours gone.
	var now := Time.get_unix_time_from_system() / 60.0
	_berries.restore(
		{"trees": {"garden": {"Event1": {"berry": "oran_berry", "stage": 0, "at": now - 245.0}}}}
	)
	assert_int(_berries.stage(MAP, "Event1")).is_equal(1)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_world.screens.handle_input(event)


func _write() -> void:
	_world.dialogue.box.set_process(false)
	_world.dialogue.box.advance(10.0)
