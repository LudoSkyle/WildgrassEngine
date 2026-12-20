extends GdUnitTestSuite

# The battle screen's pointer (feature 44): the menu's, the moves' and the
# targets' places chosen and clicked, each in the phase that shows it, the
# box shown.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World
var _picked: Array[int] = []


func before_test() -> void:
	_picked.clear()
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild double (a triple with `triple`) opened and run until the player's
## first chooses; Plainmon knows Tackle and Slash.
func _choosing(triple := false) -> WgBattleScreen:
	var mine := [&"plainmon", &"aquamon", &"leafmon"].slice(0, 3 if triple else 2)
	var foes := [&"flamon", &"birdmon", &"flamon"].slice(0, 3 if triple else 2)
	_world.add_party(
		mine.map(
			func(id: StringName) -> WgPokemon: return _world.make(id, [&"tackle", &"slash"], 30)
		)
	)
	var battle := _world.battle(
		_world.party.all(),
		foes.map(func(id: StringName) -> WgPokemon: return _world.make(id, [&"tackle"], 5))
	)
	battle.setup.double = not triple
	battle.setup.triple = triple
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgBattleScreen
	)
	screen.picked.connect(func(at: int) -> void: _picked.append(at))
	screen.run()
	_until(screen, &"menu")
	return screen


func _until(screen: WgBattleScreen, phase: StringName) -> void:
	for _step in 400:
		if screen.phase == phase:
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(phase)


func _sounds() -> Array:
	return _world.fake_audio.played.filter(
		func(played: Variant) -> bool:
			return played in ["play cursor", "play confirm", "play buzzer"]
	)


func _cursor(screen: WgBattleScreen, path: NodePath) -> Vector2:
	return (screen.get_node(path) as Control).position


func test_the_menu_takes_the_pointer_only_shown_in_its_phase() -> void:
	var screen := _choosing()
	_world.fake_audio.played.clear()
	var at := _cursor(screen, screen.menu_cursor)
	# Another phase's places, the place shown, none past the ends: nothing.
	screen.point_at(&"moves", 1)
	screen.point_at(&"menu", 0)
	screen.point_at(&"menu", 4)
	screen.point_at(&"menu", -1)
	assert_array([screen._menu_at, screen._move_at, _sounds()]).is_equal([0, 0, []])
	screen.point_at(&"menu", 2)
	screen.point_at(&"menu", 2)
	assert_int(screen._menu_at).is_equal(2)
	assert_that(_cursor(screen, screen.menu_cursor)).is_not_equal(at)
	assert_array(_sounds()).is_equal(["play cursor"])
	# The box hidden, or the screen going: nothing.
	screen._node(screen.box).visible = false
	screen.point_at(&"menu", 1)
	screen.click_on(&"menu", 1)
	screen._node(screen.box).visible = true
	screen._freed = true
	screen.point_at(&"menu", 1)
	screen._freed = false
	# A click on another phase's place, or past the end: no sound.
	screen.click_on(&"targets", 0)
	screen.click_on(&"menu", 4)
	assert_array([screen._menu_at, _picked, _sounds()]).is_equal([2, [], ["play cursor"]])
	screen.click_on(&"menu", 0)
	assert_array([_picked, _sounds()]).is_equal([[0], ["play cursor", "play confirm"]])


func test_the_moves_and_the_targets_take_the_pointer_their_cursors_shown() -> void:
	var screen := _choosing()
	screen.click_on(&"menu", 0)
	_until(screen, &"moves")
	_world.fake_audio.played.clear()
	var at := _cursor(screen, screen.move_cursor)
	screen.point_at(&"moves", 2)
	screen.point_at(&"moves", 1)
	screen.point_at(&"moves", 1)
	assert_int(screen._move_at).is_equal(1)
	assert_that(_cursor(screen, screen.move_cursor)).is_not_equal(at)
	assert_array(_sounds()).is_equal(["play cursor"])
	screen.click_on(&"moves", 0)
	_until(screen, &"targets")
	_world.fake_audio.played.clear()
	var target_at := screen._target_at
	at = _cursor(screen, screen.target_cursor)
	# Past the grid (onto the partner), or itself out of reach: nothing; a click on it, the buzzer.
	screen.point_at(&"targets", 5)
	screen.point_at(&"targets", 2)
	assert_array([screen._target_at, _sounds()]).is_equal([target_at, []])
	screen.click_on(&"targets", 2)
	assert_array(_sounds()).is_equal(["play buzzer"])
	screen.point_at(&"targets", 1 - target_at)
	assert_int(screen._target_at).is_equal(1 - target_at)
	assert_that(_cursor(screen, screen.target_cursor)).is_not_equal(at)
	screen.click_on(&"targets", 1)
	assert_array(_picked.slice(-1)).is_equal([1])


func test_a_triple_s_targets_are_wired_in_the_grid_s_order() -> void:
	var screen := _choosing(true)
	screen.click_on(&"menu", 0)
	_until(screen, &"moves")
	screen.click_on(&"moves", 0)
	_until(screen, &"targets")
	var grid := WgBattleScreen._ScreenPlaces.grid_labels(screen)
	# The places a triple's grid reorders, one it may reach.
	var places := WgBattleScreen._ScreenPlaces
	var reached := [2, 3, 4].filter(
		func(at: int) -> bool:
			return (
				at != screen._target_at
				and (
					screen.battle.active(
						places.grid_side(screen, at), places.grid_position(screen, at)
					)
					in screen._targets
				)
			)
	)
	assert_array(reached).is_not_empty()
	var moved := InputEventMouseMotion.new()
	moved.relative = Vector2(1, 0)
	(screen.get_node(grid[reached[0]]) as Control).gui_input.emit(moved)
	assert_int(screen._target_at).is_equal(reached[0])
