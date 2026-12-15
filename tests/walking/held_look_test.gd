extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")

const RIGHT := Vector2i.RIGHT

var _world: World
var _looks: WgPlayerLookService


func before_test() -> void:
	_world = World.new(self)
	_world.map()
	_looks = _world.services.player_look


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A look with a sheet of each of `states`, for the boy.
func _look(states: Array[StringName]) -> Dictionary:
	var made := WgPlayerLook.new()
	var sheets: Dictionary[StringName, Texture2D] = {}
	for state in states:
		sheets[state] = _sheet()
	made.boy = sheets
	_looks.set_look(made)
	return sheets


## The traveller on `cell`, drawn from a sheet.
func _player(cell := Vector2i(2, 2)) -> WgWalker:
	var walker := WgWalker.new()
	walker.walkers = _world.walkers
	walker.position = _world.tiles.center_of(cell)
	var drawn := WgCharacterSprite.new()
	drawn.name = "Sprite"
	drawn.sheet = _sheet()
	walker.add_child(drawn)
	_world.maps.current.entities_node().add_child(walker)
	walker.set_process(false)
	walker.facing = RIGHT
	_world.maps.traveller = walker
	_world.maps.traveller_arrived.emit(RIGHT, null)
	return walker


func _shown(player: WgWalker) -> Texture2D:
	return (player.get_node("Sprite") as WgCharacterSprite).sheet


static func _sheet() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func test_a_held_state_shows_over_the_walk_and_the_ride_until_released() -> void:
	var sheets := _look([&"walk", &"bike", &"climb_up"])
	var player := _player()
	_looks.hold(&"climb_up")
	assert_object(_shown(player)).is_same(sheets[&"climb_up"])
	_world.services.ride.ride(&"bike")
	_looks.advance()
	assert_object(_shown(player)).is_same(sheets[&"climb_up"])
	_looks.release()
	# Back to its ride's.
	assert_object(_shown(player)).is_same(sheets[&"bike"])
	assert_str(String(_looks.held)).is_empty()


func test_held_with_a_pace_the_player_steps_at_it_over_its_ride_s() -> void:
	var player := _player()
	var other := _world.walker(Vector2i(5, 5))
	var hooks := _world.hooks
	_world.services.ride.ride(&"bike")
	var riding: float = hooks.filter(&"step_pace", 3.75, [player, RIGHT, false])
	assert_float(riding).is_not_equal(7.0)
	_looks.hold(&"climb_up", 7.0)
	assert_float(hooks.filter(&"step_pace", 3.75, [player, RIGHT, false])).is_equal(7.0)
	assert_float(hooks.filter(&"step_pace", 3.75, [other, RIGHT, false])).is_equal(3.75)
	_looks.release()
	assert_float(hooks.filter(&"step_pace", 3.75, [player, RIGHT, false])).is_equal(riding)
	# Held with no pace: its own.
	_looks.hold(&"climb_up")
	assert_float(hooks.filter(&"step_pace", 3.75, [player, RIGHT, false])).is_equal(riding)


func test_a_sheet_set_before_goes_one_set_while_held_shows_until_released() -> void:
	var sheets := _look([&"walk", &"climb_up"])
	var player := _player()
	var set_sheet := _sheet()
	_looks.show_graphic(set_sheet)
	_looks.hold(&"climb_up")
	assert_object(_shown(player)).is_same(sheets[&"climb_up"])
	_looks.show_graphic(set_sheet)
	_looks.advance()
	assert_object(_shown(player)).is_same(set_sheet)
	_looks.release()
	assert_object(_shown(player)).is_same(sheets[&"walk"])


func test_a_release_with_nothing_held_changes_nothing() -> void:
	_look([&"walk"])
	var player := _player()
	var set_sheet := _sheet()
	_looks.show_graphic(set_sheet)
	_looks.release()
	_looks.advance()
	assert_object(_shown(player)).is_same(set_sheet)


func test_a_new_game_or_a_load_lets_the_held_state_go_never_saved() -> void:
	var sheets := _look([&"walk", &"climb_up"])
	var player := _player()
	_looks.hold(&"climb_up", 15.0)
	var saved := _looks.state()
	assert_bool(saved.has("held")).is_false()
	_looks.restore(saved)
	_looks.advance()
	assert_str(String(_looks.held)).is_empty()
	# Sheets made in memory come back as none: the player's own, not the held.
	assert_object(_shown(player)).is_not_same(sheets[&"climb_up"])
	assert_float(_world.hooks.filter(&"step_pace", 3.75, [player, RIGHT, false])).is_equal(3.75)
	_looks.hold(&"climb_up", 15.0)
	_looks.reset()
	assert_str(String(_looks.held)).is_empty()
	assert_float(_world.hooks.filter(&"step_pace", 3.75, [player, RIGHT, false])).is_equal(3.75)


## Advances the player and the look by `ticks` of 60 a second.
func _ticks(player: WgWalker, ticks: int) -> void:
	for _tick in ticks:
		player.advance(WgWalker.SHEET_TICK)
		_looks.advance()


func _frame(player: WgWalker) -> int:
	return (player.get_node("Sprite") as AnimatedSprite2D).frame


## The drawing shown at the start of each 6 ticks, for `ticks`.
func _drawings(player: WgWalker, ticks: int) -> Array[int]:
	var shown: Array[int] = []
	for tick in ticks:
		if tick % 6 == 0:
			shown.append(_frame(player))
		_ticks(player, 1)
	return shown


func test_played_its_drawings_show_in_turn_the_last_held_while_it_stands() -> void:
	var sheets := _look([&"walk", &"fish"])
	var player := _player()
	_looks.hold(&"fish")
	_looks.play([0, 1, 2, 3], 6, true)
	assert_object(_shown(player)).is_same(sheets[&"fish"])
	assert_array(_drawings(player, 36)).is_equal([0, 1, 2, 3, 3, 3])
	assert_bool(player.is_sheet_animating()).is_false()
	# Not held, the last goes once it ends.
	_looks.play([0, 1, 2], 6)
	_ticks(player, 30)
	assert_int(_frame(player)).is_equal(0)
	# Held, it goes as the player steps, or another animation starts or stops.
	_looks.play([0, 1, 2], 6, true)
	_ticks(player, 30)
	assert_int(_frame(player)).is_equal(2)
	player.stop_sheet_animation()
	assert_int(_frame(player)).is_equal(0)
	_looks.play([0, 1, 2], 6, true)
	_ticks(player, 30)
	player.step(Vector2i.DOWN)
	_ticks(player, 40)
	assert_int(_frame(player)).is_equal(0)


func test_played_without_a_sheet_of_its_own_nothing_plays() -> void:
	_look([&"walk"])
	var player := _player()
	_looks.hold(&"fish")
	_looks.play([0, 1, 2, 3], 6, true)
	assert_bool(player.is_sheet_animating()).is_false()


func test_a_release_after_the_sheet_waits_for_its_drawings_then_calls_back() -> void:
	var sheets := _look([&"walk", &"fish"])
	var player := _player()
	var called: Array[int] = []
	_looks.hold(&"fish")
	_looks.play([3, 2, 1, 0, 0], 6)
	_looks.release(true, func() -> void: called.append(1))
	_ticks(player, 23)
	assert_str(String(_looks.held)).is_equal("fish")
	assert_object(_shown(player)).is_same(sheets[&"fish"])
	assert_array(called).is_empty()
	_ticks(player, 1)
	assert_str(String(_looks.held)).is_empty()
	assert_object(_shown(player)).is_same(sheets[&"walk"])
	assert_array(called).is_equal([1])


func test_a_release_after_the_sheet_with_none_running_lets_go_at_once() -> void:
	var sheets := _look([&"walk", &"fish"])
	var player := _player()
	var called: Array[int] = []
	_looks.hold(&"fish")
	_looks.release(true, func() -> void: called.append(1))
	assert_str(String(_looks.held)).is_empty()
	assert_object(_shown(player)).is_same(sheets[&"walk"])
	assert_array(called).is_equal([1])


func test_a_hold_while_a_release_waits_calls_it_off() -> void:
	var sheets := _look([&"walk", &"fish", &"climb_up"])
	var player := _player()
	var called: Array[int] = []
	_looks.hold(&"fish")
	_looks.play([3, 2, 1, 0, 0], 6)
	_looks.release(true, func() -> void: called.append(1))
	_ticks(player, 6)
	_looks.hold(&"climb_up")
	_ticks(player, 60)
	assert_str(String(_looks.held)).is_equal("climb_up")
	assert_object(_shown(player)).is_same(sheets[&"climb_up"])
	_looks.release()
	assert_object(_shown(player)).is_same(sheets[&"walk"])
	assert_array(called).is_empty()


func test_a_new_game_or_a_load_calls_a_waiting_release_off() -> void:
	var player := _player()
	var called: Array[int] = []
	for leave: Callable in [_looks.reset, func() -> void: _looks.restore({})]:
		_look([&"walk", &"fish"])
		_looks.hold(&"fish")
		assert_bool(player.is_sheet_animating()).is_false()
		_looks.play([3, 2, 1, 0, 0], 6)
		_looks.release(true, func() -> void: called.append(1))
		assert_bool(player.is_sheet_animating()).is_true()
		leave.call()
		_ticks(player, 60)
		assert_str(String(_looks.held)).is_empty()
	assert_array(called).is_empty()
