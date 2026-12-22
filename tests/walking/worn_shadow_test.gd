extends GdUnitTestSuite

# The `movement` config's shadow (feature 2): worn by every walker as it
# enters, at rest and in the air, while its flag is on as a map is built.

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

var _world: World
var _picture := ""


func before_test() -> void:
	_world = World.new(self)
	_world.map({Vector2i(6, 5): T.BOG}, Vector2i(12, 12))
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root)
	_picture = _world.sandbox.root + "shadow.tres"
	var image := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	ResourceSaver.save(ImageTexture.create_from_image(image), _picture)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The movement config's shadow: its file written (the config given), its
## fields set on the config already read too.
func _shadow_config(flag := &"") -> WgMovementConfig:
	_world.sandbox.write_json("config/movement.json", {"shadow_drop": 1.0})
	var settings := _world.config.get_config(&"movement") as WgMovementConfig
	settings.shadow = _picture
	settings.shadow_flag = flag
	settings.shadow_grid = Vector2i(2, 2)
	settings.shadow_drop = 1.0
	return settings


func _worn(walker: WgWalker) -> WgWornShadow:
	return walker.get_node_or_null(^"WornShadow") as WgWornShadow


func test_with_no_shadow_in_the_config_a_walker_wears_none() -> void:
	var walker := _world.walker(Vector2i(3, 3), null, World.frames(["walk_down"]))
	assert_object(_worn(walker)).is_null()
	assert_bool((walker.get_node("Shadow") as CanvasItem).visible).is_false()


func test_each_walker_wears_the_shadow_under_its_sprite_its_bottom_under_its_feet() -> void:
	_shadow_config()
	var walker := _world.walker(Vector2i(3, 3), null, World.frames(["walk_down"]))
	var worn := _worn(walker)
	assert_object(worn).is_not_null()
	assert_int(worn.get_index()).is_equal(0)
	assert_array([worn.hframes, worn.vframes, worn.frame]).is_equal([2, 2, 0])
	# A cell of 16: its feet 8 under its origin, the shadow's bottom 1 lower.
	assert_that(worn.position).is_equal(Vector2(0, 9))
	assert_that(worn.offset).is_equal(Vector2(0, -8))
	assert_bool(worn.visible).is_true()
	walker.shadow_offset = Vector2(2, -3)
	worn.follow()
	assert_that(worn.position).is_equal(Vector2(2, 6))


func test_the_shadow_worn_hides_with_its_sprite_swimming_sinking_or_hidden_and_is_as_faint(
) -> void:
	_shadow_config()
	var walker := _world.walker(Vector2i(5, 5), null, World.frames(["walk_down"]))
	var worn := _worn(walker)
	var sprite := walker.get_node("Sprite") as CanvasItem
	var seen: Array = []
	sprite.hide()
	worn.follow()
	seen.append(worn.visible)
	sprite.show()
	sprite.modulate.a = 0.5
	walker.swims = true
	worn.follow()
	seen.append(worn.visible)
	walker.swims = false
	walker.shadow_shown = false
	worn.follow()
	seen.append(worn.visible)
	walker.shadow_shown = true
	walker.casts_shadow = false
	worn.follow()
	seen.append(worn.visible)
	walker.casts_shadow = true
	assert_bool(walker.step(Vector2i.RIGHT)).is_true()
	worn.follow()
	seen.append(worn.visible)
	walker.advance(1.0)
	walker.swamp = 0
	worn.follow()
	seen.append(worn.visible)
	assert_array(seen).is_equal([false, false, false, false, false, true])
	assert_float(worn.modulate.a).is_equal(0.5)


func test_a_walker_with_no_sprite_shows_none() -> void:
	_shadow_config()
	var walker := _world.walker(Vector2i(3, 3), null, World.frames(["walk_down"]))
	var worn := _worn(walker)
	worn.follow()
	var before := worn.visible
	walker.get_node("Sprite").free()
	worn.follow()
	assert_array([before, worn.visible]).is_equal([true, false])


func test_in_the_air_it_is_a_quarter_smaller_each_cell_high_and_none_from_four() -> void:
	_shadow_config()
	var walker := _world.walker(Vector2i(3, 3), null, World.frames(["jump_down"]))
	var worn := _worn(walker)
	var sizes: Array = []
	for height: float in [8.0, 40.0, 70.0]:
		assert_bool(walker.jump_by(Vector2i.ZERO, 1.0, height)).is_true()
		walker.advance(0.5)
		worn.follow()
		sizes.append([worn.scale.x, worn.visible])
		walker.advance(1.0)
	worn.follow()
	sizes.append([worn.scale.x, worn.visible])
	# 8 px: under a cell; 40: two cells; 70: four, none.
	assert_array(sizes).is_equal([[1.0, true], [0.5, true], [0.25, false], [1.0, true]])
	assert_that(worn.position).is_equal(Vector2(0, 9))


func test_its_flag_is_read_as_a_map_is_built_the_walkers_kept_dressed_again() -> void:
	_shadow_config(&"switch_2")
	var walker := _world.walker(Vector2i(3, 3), null, World.frames(["walk_down"]))
	assert_object(_worn(walker)).is_null()
	_world.story.set_flag(&"switch_2")
	assert_object(_worn(walker)).is_null()
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	assert_object(_worn(walker)).is_not_null()
	var entering := _world.walker(Vector2i(4, 3), null, World.frames(["walk_down"]))
	assert_object(_worn(entering)).is_not_null()
	_world.story.clear_flag(&"switch_2")
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	await await_idle_frame()
	assert_array([is_instance_valid(_worn(walker)), is_instance_valid(_worn(entering))]).is_equal(
		[false, false]
	)


func test_a_shadow_that_is_no_picture_is_logged_once_and_none_worn() -> void:
	var settings := _shadow_config()
	settings.shadow = _world.sandbox.root + "none.png"
	var first := _world.walker(Vector2i(3, 3), null, World.frames(["walk_down"]))
	var second := _world.walker(Vector2i(4, 3), null, World.frames(["walk_down"]))
	assert_array([_worn(first), _worn(second)]).is_equal([null, null])
	assert_array(_world.logged).is_equal(
		["WARN the movement config's shadow %s is no picture" % settings.shadow]
	)


func test_its_own_shadow_shows_in_the_air_unless_it_casts_none_or_wears_the_config_s() -> void:
	var walker := _world.walker(Vector2i(3, 3), null, World.frames(["jump_down"]))
	var own := walker.get_node("Shadow") as CanvasItem
	var seen: Array = []
	for casts: bool in [true, false]:
		walker.casts_shadow = casts
		assert_bool(walker.jump_by(Vector2i.ZERO, 1.0)).is_true()
		walker.advance(0.5)
		seen.append(own.visible)
		walker.advance(1.0)
	walker.casts_shadow = true
	_shadow_config()
	_world.walkers.dress(walker)
	assert_bool(walker.jump_by(Vector2i.ZERO, 1.0)).is_true()
	walker.advance(0.5)
	seen.append(own.visible)
	assert_array(seen).is_equal([true, false, false])


func test_warped_out_of_a_swamp_the_player_s_shadow_shows_at_once() -> void:
	_shadow_config()
	var player := _world.walker(Vector2i(5, 5), null, World.frames(["walk_down"]))
	_world.maps.traveller = player
	assert_bool(player.step(Vector2i.RIGHT)).is_true()
	player.advance(5.0)
	assert_that(player.cell).is_equal(Vector2i(6, 5))
	_worn(player).follow()
	assert_bool(_worn(player).visible).is_false()
	# Put on the swamp's own cell, it is still in it.
	player.place_at(Vector2i(6, 5))
	assert_int(player.swamp).is_equal(1)
	player.global_position = _world.tiles.center_of(Vector2i(2, 2))
	_world.maps.traveller_arrived.emit(Vector2i.DOWN, null)
	_worn(player).follow()
	assert_int(player.swamp).is_equal(0)
	assert_bool(_worn(player).visible).is_true()


func test_back_from_the_title_the_player_wears_the_shadow_of_the_game_loaded() -> void:
	_shadow_config(&"switch_2")
	var player := _world.walker(Vector2i(3, 3), null, World.frames(["walk_down"]))
	_world.maps.traveller = player
	assert_object(_worn(player)).is_null()
	# Back at the title the player leaves the tree; another game's flag is on,
	# its map built before the player enters it.
	var entities := player.get_parent()
	entities.remove_child(player)
	_world.story.set_flag(&"switch_2")
	_world.hooks.run(&"map_built", [_world.maps.current, &""])
	entities.add_child(player)
	assert_object(_worn(player)).is_not_null()
	entities.remove_child(player)
	_world.story.clear_flag(&"switch_2")
	entities.add_child(player)
	await await_idle_frame()
	assert_object(_worn(player)).is_null()
