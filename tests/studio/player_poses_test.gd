extends GdUnitTestSuite

# Studio's words for the player's held poses: saving and using a skill on the
# Pokémon centre sheet until `return_to_previous_state()`, watering berries,
# and running, which the engine's run action does.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const WalkerSheet := preload("res://addons/wildgrass/walking/walker_sheet.gd")

var _world: World
var _look: WgPlayerLook


func before_test() -> void:
	_world = World.new(self)
	_look = WgPlayerLook.new()
	for state: StringName in [&"walk", &"pokecenter", &"watering", &"fish"]:
		_look.boy[state] = ImageTexture.create_from_image(
			Image.create(64, 64, false, Image.FORMAT_RGBA8)
		)
	_looks().set_look(_look)
	var drawn := WgCharacterSprite.new()
	drawn.name = "Sprite"
	_world.player.add_child(drawn)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _looks() -> WgPlayerLookService:
	return _world.services.player_look


func _sheet() -> WalkerSheet:
	return _world.player.get(&"_sheet_animation") as WalkerSheet


## The drawing shown at the start of each 12 ticks, for `ticks`.
func _drawings(ticks: int) -> Array[int]:
	var shown: Array[int] = []
	for tick in ticks:
		if tick % 12 == 0:
			shown.append(_sheet().cell.x)
		_world.player.advance(WgWalker.SHEET_TICK)
		_looks().advance()
	return shown


func test_saving_it_faces_up_its_four_drawings_the_last_kept_until_it_returns() -> void:
	_world.player.facing = Vector2i.LEFT
	await _world.run_script("gp.enter_in_saving_state()")
	assert_that(_looks().held).is_equal(&"pokecenter")
	assert_that(_world.player.facing).is_equal(Vector2i.UP)
	assert_array(_drawings(72)).is_equal([0, 1, 2, 3, 3, 3])
	assert_int(_sheet().held_cell.x).is_equal(3)
	await _world.run_script("gp.return_to_previous_state()")
	assert_str(String(_looks().held)).is_empty()
	assert_that(_world.player.facing).is_equal(Vector2i.LEFT)
	assert_int(_sheet().held_cell.x).is_equal(-1)
	assert_bool(_world.story.has_value(&"studio_prelock_direction")).is_false()


func test_a_skill_faces_right_and_a_second_pose_keeps_the_first_direction() -> void:
	_world.player.facing = Vector2i.DOWN
	await _world.run_script("gp.enter_in_using_skill_state()")
	assert_that(_world.player.facing).is_equal(Vector2i.RIGHT)
	assert_bool(_world.player.is_sheet_animating()).is_true()
	await _world.run_script("gp.enter_in_saving_state()")
	assert_that(_world.player.facing).is_equal(Vector2i.UP)
	await _world.run_script("gp.return_to_previous_state()")
	assert_that(_world.player.facing).is_equal(Vector2i.DOWN)
	assert_bool(_world.player.is_sheet_animating()).is_false()


func test_returning_lets_no_other_state_go_and_another_character_poses_not() -> void:
	_world.player.facing = Vector2i.LEFT
	_looks().hold(&"fish")
	await _world.run_script("gp.return_to_previous_state()")
	assert_that(_looks().held).is_equal(&"fish")
	assert_that(_world.player.facing).is_equal(Vector2i.LEFT)
	_looks().release()
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script("ge(4).enter_in_saving_state()", event)
	assert_str(String(_looks().held)).is_empty()
	assert_that(event.facing).is_equal(Vector2i.DOWN)
	await _world.run_script("gp.enter_in_saving_state()")
	await _world.run_script("ge(4).return_to_previous_state()", event)
	assert_that(_looks().held).is_equal(&"pokecenter")


func test_a_look_without_the_pokecenter_sheet_is_told_and_nothing_held() -> void:
	_look.boy.erase(&"pokecenter")
	_world.player.facing = Vector2i.LEFT
	await _world.run_script("gp.enter_in_using_skill_state()")
	assert_str(String(_looks().held)).is_empty()
	assert_that(_world.player.facing).is_equal(Vector2i.LEFT)
	assert_bool(_world.story.has_value(&"studio_prelock_direction")).is_false()
	assert_array(_world.logged_lines("no pokecenter sheet")).has_size(1)


func test_watering_berries_holds_its_sheet_at_the_walk_s_pace_until_left() -> void:
	await _world.run_script("gp.enter_in_watering_berries_state()")
	assert_that(_looks().held).is_equal(&"watering")
	assert_float(_looks().held_pace(4.0, _world.player, Vector2i.UP, false)).is_equal(4.0)
	var event := _world.event_at(Vector2i(2, 3), 4)
	await _world.run_script("ge(4).leave_watering_berries_state()", event)
	assert_that(_looks().held).is_equal(&"watering")
	await _world.run_script("gp.leave_watering_berries_state()")
	assert_str(String(_looks().held)).is_empty()
	# Another state held stays.
	_looks().hold(&"fish")
	await _world.run_script("gp.leave_watering_berries_state()")
	assert_that(_looks().held).is_equal(&"fish")
	_looks().release()
	await _world.run_script("ge(4).enter_in_watering_berries_state()", event)
	assert_str(String(_looks().held)).is_empty()


func test_running_changes_nothing_the_run_action_runs() -> void:
	await _world.run_script("gp.enter_in_running_state()")
	assert_bool(_world.player.is_running).is_false()
	assert_str(String(_looks().held)).is_empty()
	assert_bool(_world.story.has(&"switch_52")).is_false()


func test_the_look_takes_studio_s_misc2_sheet_as_watering() -> void:
	var folder := _world.sandbox.root + "graphics/characters/"
	DirAccess.make_dir_recursive_absolute(folder)
	for suffix: String in ["walk", "misc2"]:
		Image.create(64, 64, false, Image.FORMAT_RGBA8).save_png(
			folder + "hero_m_" + suffix + ".png"
		)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	await _world.run_script('gp.set_appearance_set("hero")')
	assert_array(_looks().look.boy.keys()).is_equal([&"walk", &"watering"])
