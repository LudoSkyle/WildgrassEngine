extends GdUnitTestSuite

# Studio's VS of a trainer's battle (feature 33, step 9), as the
# reference's sixth generation: its backdrop turned and going along its
# own lines, its band grown from row 90, its halos going left, under the
# trainers' artworks; its pictures read as the game starts.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Studio's screen opened on Joey's battle.
func _screen() -> WgBattleScreen:
	var joey := WgTrainer.new()
	joey.title = "Youngster"
	joey.name = "Joey"
	joey.picture = ImageTexture.create_from_image(Image.create(80, 80, false, Image.FORMAT_RGBA8))
	var battle := _world.battle([_world.make(&"plainmon")], [_world.make(&"flamon")], 1, &"trainer")
	battle.setup.trainers.assign([joey])
	return _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen


func _parts(vs: WgStudioBattleVs) -> Array[Sprite2D]:
	var parts: Array[Sprite2D] = []
	for child in vs.get_children():
		if child is Sprite2D and not child in vs.smalls:
			parts.append(child as Sprite2D)
	return parts


func test_its_pictures_under_the_artworks_the_box_over_it() -> void:
	var screen := _screen()
	var vs := screen.get_node(screen.vs) as WgStudioBattleVs
	assert_array([vs.visible, vs.mouse_filter]).is_equal([true, Control.MOUSE_FILTER_IGNORE])
	assert_int(vs.get_index()).is_less(screen.get_node(screen.box).get_index())
	assert_int(vs.get_index()).is_less(screen.get_node(screen.trainer_pictures[0]).get_index())
	var parts := _parts(vs)
	var sizes := []
	for part in parts:
		sizes.append(part.texture.get_size())
	assert_array(sizes).is_equal(
		[
			Vector2(640, 480),
			Vector2(320, 240),
			Vector2(320, 240),
			Vector2(640, 240),
			Vector2(640, 240)
		]
	)
	# Its small artwork over its pictures.
	assert_int(vs.smalls[0].get_index()).is_equal(parts.size())
	# The backdrop turned 3°, round its middle, in the screen's middle.
	assert_array([parts[0].centered, parts[0].position]).is_equal([true, Vector2(160, 120)])
	assert_float(parts[0].rotation_degrees).is_equal_approx(3.0, 0.0001)
	assert_array([parts[1].offset, parts[1].position]).is_equal([Vector2(0, -90), Vector2(0, 90)])


func test_its_backdrop_band_and_halos_move_at_the_screen_s_clock() -> void:
	var screen := _screen()
	var vs := screen.get_node(screen.vs) as WgStudioBattleVs
	var parts := _parts(vs)
	for _tick in 4:
		screen.advance(0.05)
	# 0.2 s in: the band a third grown, half seen.
	assert_vector(Vector2(parts[1].scale.y, parts[1].modulate.a)).is_equal_approx(
		Vector2(0.3875, 0.5), Vector2.ONE * 0.0001
	)
	vs.show_at(0.125)
	# The halo a quarter of its way left, the next behind it.
	assert_array([parts[3].position.x, parts[4].position.x]).is_equal([-160.0, 480.0])
	vs.show_at(1.0)
	# Along its lines: up the left, 3° from level.
	assert_vector(parts[0].position).is_equal_approx(
		Vector2(137.1134, 118.8006), Vector2.ONE * 0.001
	)
	assert_vector(WgStudioBattleVs.backdrop_at(0.0)).is_equal(Vector2(160, 120))
	# Back every 120 pixels: a loop's end is its start.
	assert_vector(WgStudioBattleVs.backdrop_at(10.0)).is_equal_approx(
		Vector2(160, 120), Vector2.ONE * 0.001
	)


func test_its_pictures_are_read_as_the_game_starts() -> void:
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	WgStudioBattleScreen._prepare(_world.services)
	for picture_name: String in WgStudioBattleVs.PICTURES:
		var key := "picture " + look.interface_folder.path_join(picture_name + ".png")
		assert_bool(look.built.has(key)).override_failure_message(picture_name).is_true()


func test_without_its_pictures_it_draws_nothing() -> void:
	for picture_name: String in WgStudioBattleVs.PICTURES:
		var look := _world.config.get_config(&"look") as WgStudioLookConfig
		DirAccess.remove_absolute(look.interface_folder.path_join(picture_name + ".png"))
	var screen := _screen()
	var vs := screen.get_node(screen.vs) as WgStudioBattleVs
	for part in _parts(vs):
		assert_object(part.texture).is_null()
	screen.advance(0.05)
	assert_bool(vs.visible).is_true()


func test_drawn_before_its_setup_it_holds_nothing() -> void:
	var vs := WgStudioBattleVs.new()
	vs.show_at(1.0)
	assert_float(vs.seconds).is_equal(1.0)
	assert_int(vs.get_child_count()).is_zero()
	vs.free()
