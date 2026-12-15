extends GdUnitTestSuite

# Studio's words for the player's fishing pose, as the sample's rods' common
# events call them: `enter_in_fishing_state()` and `leave_fishing_state()`.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const MapBuilder := preload("res://tests/support/map_builder.gd")
const WalkerSheet := preload("res://addons/wildgrass/walking/walker_sheet.gd")

var _world: World
var _sheets: Dictionary[StringName, Texture2D] = {}


func before_test() -> void:
	_world = World.new(self)
	var look := WgPlayerLook.new()
	for state: StringName in [&"walk", &"surf", &"bike", &"bike_stop", &"fish", &"surf_fish"]:
		_sheets[state] = ImageTexture.create_from_image(
			Image.create(64, 64, false, Image.FORMAT_RGBA8)
		)
	look.boy = _sheets
	_looks().set_look(look)
	# Its drawings are played on the sheet the player is drawn from.
	var drawn := WgCharacterSprite.new()
	drawn.name = "Sprite"
	_world.player.add_child(drawn)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _looks() -> WgPlayerLookService:
	return _world.services.player_look


## Advances the player and its look by `ticks` of 60 a second.
func _ticks(ticks: int) -> void:
	for _tick in ticks:
		_world.player.advance(WgWalker.SHEET_TICK)
		_looks().advance()


## The drawing shown at the start of each 6 ticks, for `ticks`.
func _drawings(ticks: int) -> Array[int]:
	var shown: Array[int] = []
	for tick in ticks:
		if tick % 6 == 0:
			shown.append(_sheet().cell.x)
		_ticks(1)
	return shown


## The player's sheet animation.
func _sheet() -> WalkerSheet:
	return _world.player.get(&"_sheet_animation") as WalkerSheet


func _lowered() -> float:
	return _world.player.look_offset.y


func test_on_foot_it_fishes_lower_its_drawings_0_to_3_each_6_frames_the_last_held() -> void:
	await _world.run_script("gp.enter_in_fishing_state()")
	assert_that(_looks().held).is_equal(&"fish")
	# 8 of Studio's units, a quarter of a cell.
	assert_float(_lowered()).is_equal(4.0)
	assert_bool(_world.holds("gp.offset_screen_y == 8", null)).is_true()
	assert_array(_drawings(36)).is_equal([0, 1, 2, 3, 3, 3])
	assert_bool(_world.player.is_sheet_animating()).is_false()
	# Ended, the last is kept while it stands.
	assert_int(_sheet().held_cell.x).is_equal(3)
	await _world.run_script("gp.leave_fishing_state()")
	assert_array(_drawings(18)).is_equal([3, 2, 1])
	_ticks(5)
	assert_int(_sheet().cell.x).is_equal(0)
	assert_that(_looks().held).is_equal(&"fish")
	assert_float(_lowered()).is_equal(4.0)
	_ticks(1)
	assert_str(String(_looks().held)).is_empty()
	assert_float(_lowered()).is_equal(0.0)


func test_surfing_it_fishes_on_its_surf_fish_sheet_where_it_floats_then_surfs_on() -> void:
	_world.services.ride.restore({"mode": "surf"})
	await _world.run_script("gp.enter_in_fishing_state()")
	assert_that(_looks().held).is_equal(&"surf_fish")
	assert_float(_lowered()).is_equal(0.0)
	_ticks(30)
	await _world.run_script("gp.leave_fishing_state()")
	_ticks(25)
	assert_str(String(_looks().held)).is_empty()
	assert_bool(_world.services.ride.surfing()).is_true()
	assert_object((_world.player.get_node("Sprite") as WgCharacterSprite).sheet).is_same(
		_sheets[&"surf"]
	)


func test_on_a_bike_it_gets_off_to_fish_and_leaving_walks_on() -> void:
	var ride := _world.services.ride
	await _world.run_script("gp.enter_in_cycling_state()")
	assert_bool(ride.riding()).is_true()
	await _world.run_script("gp.enter_in_fishing_state()")
	assert_bool(ride.riding()).is_false()
	assert_that(_looks().held).is_equal(&"fish")
	_ticks(30)
	await _world.run_script("gp.leave_fishing_state()")
	_ticks(25)
	assert_bool(ride.riding()).is_false()
	assert_object((_world.player.get_node("Sprite") as WgCharacterSprite).sheet).is_same(
		_sheets[&"walk"]
	)


func test_another_character_never_fishes_and_leaving_unfished_changes_nothing() -> void:
	var event := _world.event_at(Vector2i(2, 2), 4)
	await _world.run_script("ge(4).enter_in_fishing_state()", event)
	assert_str(String(_looks().held)).is_empty()
	assert_float(event.look_offset.y).is_equal(0.0)
	await _world.run_script("ge(4).leave_fishing_state()\ngp.leave_fishing_state()", event)
	assert_str(String(_looks().held)).is_empty()
	assert_float(_lowered()).is_equal(0.0)
	assert_bool(_world.player.is_sheet_animating()).is_false()


func test_a_new_game_mid_pose_lets_it_go_and_stands_the_player_at_its_cell() -> void:
	await _world.run_script("gp.enter_in_fishing_state()")
	_ticks(30)
	_world.save.new_game()
	assert_str(String(_looks().held)).is_empty()
	assert_float(_lowered()).is_equal(0.0)


func test_a_map_change_mid_pose_keeps_it_and_the_leave_still_stands_it_up() -> void:
	var build := MapBuilder.new(_world.sandbox)
	var field := build.map(&"field")
	field.size = Vector2i(20, 20)
	MapBuilder.spawn(field, "Spawn", Vector2(80, 80))
	build.save("field", field)
	await _world.run_script("gp.enter_in_fishing_state()")
	_ticks(30)
	await _world.maps.go_to(&"field", &"Spawn")
	assert_that(_looks().held).is_equal(&"fish")
	assert_float(_lowered()).is_equal(4.0)
	await _world.run_script("gp.leave_fishing_state()")
	_ticks(25)
	assert_str(String(_looks().held)).is_empty()
	assert_float(_lowered()).is_equal(0.0)
