extends GdUnitTestSuite

# The level the traveller stands on after a warp: its door's or spawn
# point's; a transfer's own, else the traveller's where a deck is.

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const T := preload("res://tests/support/tile_builder.gd")

const UP := Vector2i.UP
const DOWN := Vector2i.DOWN
const CONTACT := WgDoor.Kind.CONTACT
const EXIT := WgDoor.Kind.EXIT

var _world: World
var _player: WgWalker


func before_test() -> void:
	_world = World.new(self)
	var build := MapBuilder.new(_world.sandbox)
	# A village: a deck on column 5, a house's door on it at (5, 4).
	var village := build.map(&"", Vector2i(12, 12))
	var deck := {}
	for y in range(4, 8):
		deck[Vector2i(5, y)] = T.DECK
	T.layer(village, T.tile_set(), deck)
	MapBuilder.spawn(village, "Ground", Vector2(24, 24))
	MapBuilder.spawn(village, "Deck", Vector2(88, 104), UP).level = 1
	MapBuilder.door(village, "Stairs", Vector2(88, 120), &"house", &"Mat", EXIT, DOWN).level = 1
	MapBuilder.spawn(village, "Air", Vector2(24, 40)).level = 1
	var door := MapBuilder.door(
		village, "HouseDoor", Vector2(88, 72), &"house", &"Mat", CONTACT, DOWN
	)
	door.level = 1
	build.save("village", village)
	var house := build.map(&"", Vector2i(12, 12))
	MapBuilder.door(house, "Mat", Vector2(40, 104), &"village", &"HouseDoor", EXIT, DOWN)
	build.save("house", house)
	_player = WgWalker.new()
	_player.walkers = _world.walkers
	_world.maps.traveller = _player


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _go(map: StringName, point: StringName) -> void:
	await _world.maps.go_to(map, point)
	_player.set_process(false)


func _use(door: StringName) -> void:
	await _world.maps.use(_world.maps.current.find_point(door) as WgDoor)


func test_a_house_on_a_deck_is_left_onto_the_deck_and_entered_onto_the_ground() -> void:
	await _go(&"house", &"Mat")
	await _use(&"Mat")
	assert_that(_player.cell).is_equal(Vector2i(5, 5))
	assert_int(_player.level).is_equal(1)
	assert_int(_player.z_index).is_equal(2)
	assert_object(_world.walkers.at(Vector2i(5, 5), 1)).is_same(_player)
	assert_bool(_player.step(DOWN)).is_true()
	_player.advance(1.0)
	await _use(&"HouseDoor")
	assert_int(_player.level).is_equal(0)
	assert_int(_player.z_index).is_equal(0)
	assert_bool(_player.step(UP)).is_true()


func test_a_spawn_point_and_an_exit_door_give_their_level_known_to_all_who_hear_of_the_arrival(
) -> void:
	var heard: Array[int] = []
	_world.maps.traveller_arrived.connect(
		func(_direction: Vector2i, _point: Node2D) -> void: heard.append(_player.level)
	)
	await _go(&"village", &"Deck")
	await _go(&"village", &"Ground")
	await _go(&"village", &"Stairs")
	assert_array(heard).is_equal([1, 0, 1])


func test_a_level_with_no_deck_there_is_logged_and_the_ground_taken() -> void:
	await _go(&"village", &"Air")
	assert_int(_player.level).is_equal(0)
	assert_array(_world.logged).is_equal(
		["WARN village: no deck of level 1 at (1, 2) to arrive on: on the ground"]
	)


func test_a_transfer_keeps_the_level_on_a_deck_only_unless_it_gives_one() -> void:
	await _go(&"village", &"Deck")
	await _world.maps.transfer(&"", Vector2i(5, 7), UP, &"none")
	assert_int(_player.level).is_equal(1)
	await _world.maps.transfer(&"", Vector2i(5, 6), UP, &"none", -1.0, 0)
	assert_int(_player.level).is_equal(0)
	await _world.maps.transfer(&"", Vector2i(5, 7), UP, &"none")
	assert_int(_player.level).is_equal(0)
	await _world.maps.transfer(&"", Vector2i(5, 6), UP, &"none", -1.0, 1)
	assert_int(_player.level).is_equal(1)
	# No deck in the house: it could not take a step there on level 1.
	await _world.maps.transfer(&"house", Vector2i(5, 6), UP, &"none")
	assert_int(_player.level).is_equal(0)
	assert_array(_world.logged).is_empty()


func test_a_game_started_on_a_cell_starts_on_the_ground() -> void:
	await _go(&"village", &"Deck")
	await _world.maps.go_to_cell(&"village", Vector2i(5, 6))
	assert_int(_player.level).is_equal(0)


func test_the_transfer_command_and_a_script_s_transfer_give_their_level() -> void:
	await _go(&"village", &"Ground")
	var command := WgEventTransfer.new()
	assert_int(command.level).is_equal(-1)
	command.cell = Vector2i(5, 6)
	command.transition = &"none"
	command.level = 1
	_world.events.main.setup([command] as Array[WgEventCommand], null)
	await _frames(5)
	assert_that(_player.cell).is_equal(Vector2i(5, 6))
	assert_int(_player.level).is_equal(1)
	_world.events.main.run_script('await transfer(&"", Vector2i(5, 7), Vector2i.UP, 0)')
	await _frames(60)
	assert_that(_player.cell).is_equal(Vector2i(5, 7))
	assert_int(_player.level).is_equal(0)


func _frames(count: int) -> void:
	for _frame in count:
		_world.events.advance(1.0 / 60.0)
		await get_tree().process_frame
