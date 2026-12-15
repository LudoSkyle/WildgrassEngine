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
	var walker := _world.walker(cell)
	var drawn := WgCharacterSprite.new()
	drawn.name = "Sprite"
	drawn.sheet = _sheet()
	walker.add_child(drawn)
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
