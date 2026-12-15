extends GdUnitTestSuite

# Studio's words for the scripts of a rocky wall's climb, as the sample's
# map 007 calls them: the player's climbing states, the system tag of a
# cell, the particle on a character's cell.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const RIGHT := Vector2i.RIGHT

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _looks() -> WgPlayerLookService:
	return _world.services.player_look


func _pace() -> float:
	return float(_world.hooks.filter(&"step_pace", 3.75, [_world.player, RIGHT, false]))


func test_the_player_climbs_up_or_down_at_the_reference_s_speed_5_another_character_never() -> void:
	var event := _world.event_at(Vector2i(2, 2), 4)
	await _world.run_script("ge(4).enter_in_climbing_up_state()", event)
	assert_str(String(_looks().held)).is_empty()
	await _world.run_script("gp.enter_in_climbing_up_state()", event)
	assert_that(_looks().held).is_equal(&"climb_up")
	assert_float(_pace()).is_equal(15.0)
	await _world.run_script("gp.enter_in_climbing_down_state()", event)
	assert_that(_looks().held).is_equal(&"climb_down")
	await _world.run_script("gp.leave_climbing_state()", event)
	assert_str(String(_looks().held)).is_empty()
	assert_float(_pace()).is_equal(3.75)


func test_on_a_bike_it_climbs_at_the_climb_s_pace_then_rides_on() -> void:
	var ride := _world.services.ride
	await _world.run_script("gp.enter_in_cycling_state()")
	var riding := _pace()
	await _world.run_script("gp.enter_in_climbing_up_state()")
	assert_float(_pace()).is_equal(15.0)
	assert_that(ride.mode).is_equal(&"bike")
	await _world.run_script("gp.leave_climbing_state()")
	assert_that(ride.mode).is_equal(&"bike")
	assert_float(_pace()).is_equal(riding)


func test_leaving_keeps_the_script_s_shadow_and_without_a_climb_changes_nothing() -> void:
	var set_sheet := _world.sheet
	_looks().show_graphic(set_sheet)
	await _world.run_script("gp.shadow_disabled = true\ngp.leave_climbing_state()")
	assert_bool(_world.player.shadow_shown).is_false()
	assert_bool(_looks().graphic_set).is_true()
	assert_float(_pace()).is_equal(3.75)
	await _world.run_script("gp.enter_in_climbing_up_state()\ngp.leave_climbing_state()")
	assert_bool(_world.player.shadow_shown).is_false()


func test_a_cell_s_system_tag_is_read_from_the_map_s_origin() -> void:
	var layer: TileMapLayer = _world.maps.current.find_children("*", "TileMapLayer", true, false)[0]
	layer.set_cell(Vector2i(3, 4), 0, T.ROCK_WALL)
	assert_bool(_world.holds("gm.system_tag_here(3, 4, SystemTags.RClimb)", null)).is_true()
	assert_bool(_world.holds("gm.system_tag_here(4, 4, SystemTags.RClimb)", null)).is_false()
	assert_bool(_world.holds("gm.system_tag_here(3, 4, SystemTags.TGrass)", null)).is_false()


func test_a_particle_plays_on_the_character_s_cell() -> void:
	_world.particles._loaded[&"rock_climb"] = WgParticle.new()
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	_world.player.add_child(sprite)
	var event := _world.event_at(Vector2i(2, 2), 4)
	await _world.run_script('particles.add_particle(gp, &"rock_climb")', event)
	await _world.run_script('particles.add_particle(4, &"rock_climb")', event)
	var shown := _world.particles.shown
	assert_int(shown.size()).is_equal(1)
	assert_that(shown[0].id).is_equal(&"rock_climb")
	assert_that(shown[0].cell).is_equal(_world.player.cell)
