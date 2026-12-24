extends GdUnitTestSuite

# Doors drawn opening (`WgDoor.opens()`): the player goes in and comes out of
# a house's door that opens, then shuts. The town's door stands on (5, 4),
# the player below it; the house's mat on (2, 6).

const World := preload("res://tests/support/walking_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const Events := preload("res://tests/events/events_test.gd")

const UP := Vector2i.UP
const DOWN := Vector2i.DOWN
const DOOR := Vector2i(5, 4)
## Two frames at 40 a second.
const OPENING := 0.05

var _world: World
var _player: WgWalker
## The doors' moves, [name, opening], and the player's cell and sight then.
var _moves: Array = []


func before_test() -> void:
	_world = World.new(self)
	_moves.clear()
	_world.maps.door_moved.connect(
		func(door: WgDoor, opening: bool) -> void:
			_moves.append([String(door.name), opening, _player.cell, _player.visible])
	)


func after_test() -> void:
	Input.action_release("ui_up")
	_world.root.free()
	_world.cleanup()


## Saves the town (`event` in it) and the house, `target` the house's door
## leads to; the player starts on `point` of `map`.
func _start(map: StringName, point: StringName, event: WgEvent = null, target := &"house") -> void:
	var build := MapBuilder.new(_world.sandbox)
	var town := build.map(&"town", Vector2i(12, 12))
	MapBuilder.spawn(town, "Spawn", _world.tiles.center_of(DOOR + DOWN), UP)
	var door := MapBuilder.door(
		town, "HouseDoor", _world.tiles.center_of(DOOR), target, &"Mat", WgDoor.Kind.CONTACT, DOWN
	)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = SpriteFrames.new()
	sprite.sprite_frames.add_animation(&"open")
	sprite.sprite_frames.set_animation_speed(&"open", 40.0)
	for _index in 2:
		sprite.sprite_frames.add_frame(&"open", PlaceholderTexture2D.new())
	door.add_child(sprite)
	if event != null:
		town.entities_node().add_child(event)
	build.save("town", town)
	var house := build.map(&"house", Vector2i(12, 12))
	MapBuilder.door(
		house,
		"Mat",
		_world.tiles.center_of(Vector2i(2, 6)),
		&"town",
		&"HouseDoor",
		WgDoor.Kind.EXIT,
		DOWN
	)
	build.save("house", house)
	_player = WgWalker.new()
	_player.walkers = _world.walkers
	_player.add_child(WgPlayerInput.new())
	_world.maps.traveller = _player
	await _world.maps.go_to(map, point)
	_player.set_process(false)


func _door() -> WgDoor:
	return _world.maps.current.find_point(&"HouseDoor") as WgDoor


func _wait(seconds := OPENING + 0.1) -> void:
	await get_tree().create_timer(seconds).timeout


func _press_up() -> void:
	Input.action_press("ui_up")
	_player.advance(0.2)


func test_the_door_opens_the_player_goes_in_it_shuts_then_warps() -> void:
	await _start(&"town", &"Spawn")
	_press_up()
	assert_array(_moves).is_equal([["HouseDoor", true, DOOR + DOWN, true]])
	assert_bool(_player.is_moving).is_false()
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	await _wait()
	assert_bool(_player.is_moving).is_true()
	var sprite := _door().get_node("Sprite") as AnimatedSprite2D
	assert_int(sprite.frame).is_equal(1)
	assert_bool(sprite.is_playing()).is_false()
	_player.advance(1.0)
	assert_array(_moves.back()).is_equal(["HouseDoor", false, DOOR, false])
	assert_that(_world.maps.current_id).is_equal(&"town")
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	await _wait()
	assert_that(_world.maps.current_id).is_equal(&"house")
	assert_that(_player.cell).is_equal(Vector2i(2, 6))
	assert_bool(_player.visible).is_true()
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_arriving_at_it_the_player_comes_out_once_the_map_shows_and_it_shuts() -> void:
	await _start(&"house", &"Mat")
	_player.step(DOWN)
	assert_that(_world.maps.current_id).is_equal(&"town")
	assert_array(_moves).is_equal([["HouseDoor", true, DOOR, false]])
	assert_bool(_world.walkers.is_busy(_player)).is_true()
	await _wait()
	assert_bool(_player.visible).is_true()
	assert_bool(_player.is_moving).is_true()
	_player.advance(1.0)
	assert_that(_player.cell).is_equal(DOOR + DOWN)
	assert_that(_player.facing).is_equal(DOWN)
	assert_array(_moves.back()).is_equal(["HouseDoor", false, DOOR + DOWN, true])
	assert_bool(_world.walkers.is_busy(_player)).is_false()
	await _wait()
	assert_int((_door().get_node("Sprite") as AnimatedSprite2D).frame).is_equal(0)


func test_a_scene_that_starts_on_arrival_finds_the_player_out_the_door_shut() -> void:
	var event := WgEvent.new()
	event.event_id = 1
	event.position = _world.tiles.center_of(Vector2i(9, 9))
	event.pages = [
		Events.page(
			[Events.switch_on(1)] as Array[WgEventCommand], {"trigger": WgEventPage.Trigger.AUTORUN}
		)
	]
	await _start(&"house", &"Mat", event)
	_player.step(DOWN)
	assert_that(_player.cell).is_equal(DOOR + DOWN)
	assert_bool(_player.visible).is_true()
	assert_array(_moves).is_empty()


func test_a_warp_meanwhile_ends_it_the_player_shown_and_free() -> void:
	await _start(&"town", &"Spawn")
	_press_up()
	Input.action_release("ui_up")
	# On the same map: the door is still there.
	await _world.maps.go_to(&"town", &"Spawn")
	await _wait()
	assert_bool(_player.is_moving).is_false()
	assert_bool(_world.walkers.is_busy(_player)).is_false()
	_press_up()
	Input.action_release("ui_up")
	await _world.maps.go_to(&"house", &"Mat")
	await _wait()
	assert_bool(_player.is_moving).is_false()
	assert_that(_player.cell).is_equal(Vector2i(2, 6))
	assert_bool(_world.walkers.is_busy(_player)).is_false()
	# While it comes out.
	_player.step(DOWN)
	assert_bool(_player.visible).is_false()
	await _world.maps.go_to(&"house", &"Mat")
	await _wait()
	assert_bool(_player.visible).is_true()
	assert_bool(_player.is_moving).is_false()
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_a_door_leading_nowhere_shows_the_player_again_free() -> void:
	await _start(&"town", &"Spawn", null, &"nowhere")
	_press_up()
	Input.action_release("ui_up")
	await _wait()
	_player.advance(1.0)
	await _wait()
	assert_that(_world.maps.current_id).is_equal(&"town")
	assert_bool(_player.visible).is_true()
	assert_bool(_world.walkers.is_busy(_player)).is_false()


func test_someone_come_in_the_way_meanwhile_the_door_shuts_the_player_free() -> void:
	await _start(&"town", &"Spawn")
	_press_up()
	Input.action_release("ui_up")
	var other := WgWalker.new()
	other.walkers = _world.walkers
	other.position = _world.tiles.center_of(DOOR)
	_world.maps.current.entities_node().add_child(other)
	other.set_process(false)
	await _wait()
	assert_bool(_player.is_moving).is_false()
	assert_array(_moves.back()).is_equal(["HouseDoor", false, DOOR + DOWN, true])
	assert_bool(_world.walkers.is_busy(_player)).is_false()
