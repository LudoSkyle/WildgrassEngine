extends GdUnitTestSuite

# Studio's trainer transitions into a battle (feature 33, step 9), drawn
# over the map as the reference's, by their id: the first games' going
# black a cell at a time, the sixth generation's tiles, the third games'
# and the Battle Frontier's going black as a cave, the fourth games' a
# cell grown, turned, then their sheets played, Red's a ball then
# Crystal's sheet, the fifth generation's zoomed then pinched, Diamond's
# gym leaders' a bar, the VS, a mugshot and a name, Team Rocket's strobes,
# the map opening, a mugshot and a name passing.

const Transitions := preload("res://tests/studio/support/studio_transition_world.gd")
const Pinch := preload("res://addons/wildgrass/studio/look/studio_transition_pinch.gd")
const Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const Rocket := preload("res://addons/wildgrass/studio/look/studio_transition_rocket.gd")

var _transitions: Transitions
var _world: Transitions.World


func before_test() -> void:
	_transitions = Transitions.new(self)
	_world = _transitions.world


func after_test() -> void:
	_transitions.free_all()


func _picture(picture_name: String) -> Texture2D:
	return _transitions.picture(picture_name)


func _opened(kind: StringName, id: int, trainer: WgTrainer = null) -> WgStudioBattleTransition:
	return _transitions.opened(kind, id, trainer)


func _veil(transition: WgBattleTransition) -> Color:
	return Transitions.veil(transition)


func test_red_s_trainer_one_flashes_over_a_ball_then_crystal_s_sheet() -> void:
	var transition := _opened(&"trainer", 8)
	var ball := transition.get_node(^"Ball") as TextureRect
	var sheet := transition.get_node(^"Sheet") as TextureRect
	var atlas := sheet.texture as AtlasTexture
	# Three quarters as big, in the screen's middle, under the sheet.
	(
		assert_array(
			[
				ball.texture,
				ball.position,
				ball.size,
				ball.mouse_filter,
				ball.get_index() < sheet.get_index(),
				atlas.atlas,
				sheet.size,
			]
		)
		. is_equal(
			[
				_picture("transitions/pokeball_gold"),
				Vector2(40, 0),
				Vector2(240, 240),
				Control.MOUSE_FILTER_IGNORE,
				true,
				_picture("transitions/crystal_wild"),
				Vector2(320, 240),
			]
		)
	)
	transition.draw_at(0.125)
	assert_array([ball.visible, sheet.visible, _veil(transition)]).is_equal(
		[true, false, Color(1, 1, 1, 180 / 255.0)]
	)
	# Its 30 cells in 1 s, the nearest to the time passed.
	transition.draw_at(1.5 + 0.5)
	assert_array([sheet.visible, atlas.region, _veil(transition).a]).is_equal(
		[true, Rect2(200, 30, 40, 30), 0.0]
	)
	transition.draw_at(1.5 + 1.0)
	assert_array([atlas.region, _veil(transition)]).is_equal(
		[Rect2(360, 60, 40, 30), Color(0, 0, 0, 1)]
	)
	transition.close()


func test_the_fifth_generation_s_trainer_one_zooms_the_map_a_little_then_pinches_it() -> void:
	var transition := _opened(&"trainer", 9)
	var pinch := transition.get_node(^"Pinch") as ColorRect
	var drawn := func() -> Array:
		var shown := []
		for parameter: StringName in [&"radius", &"strength", &"fall", &"zoom"]:
			shown.append(
				snappedf((pinch.material as ShaderMaterial).get_shader_parameter(parameter), 0.0001)
			)
		return shown
	# No flash: zoomed in 0.1 s, then pinched in 1.4 s; then black.
	transition.draw_at(0.05)
	assert_array([pinch.visible, drawn.call(), _veil(transition).a]).is_equal(
		[true, [0.0, 1.0, 0.5, 1.05], 0.0]
	)
	transition.draw_at(0.1 + 0.7)
	assert_array([drawn.call(), _veil(transition).a]).is_equal([[0.25, 1.0, 0.5, 1.1], 0.0])
	transition.draw_at(1.5)
	assert_array([drawn.call(), _veil(transition)]).is_equal(
		[[0.5, 1.0, 0.5, 1.1], Color(0, 0, 0, 1)]
	)
	transition.draw_at(transition.length())
	assert_array(drawn.call()).is_equal([0.5, 1.0, 0.5, 1.1])
	assert_array(Pinch.trainer_at(-0.1)).is_equal([0.0, 1.0, 0.5, 1.0])
	transition.close()


func test_the_sixth_generation_s_trainer_one_goes_black_in_tiles_from_the_right() -> void:
	var transition := _opened(&"trainer", 0)
	var tiles := transition.get_node(^"Tiles") as Control
	assert_int(tiles.get_index()).is_greater(transition.get_node(transition.veil).get_index())
	var first := tiles.get_node(^"0_0") as TextureRect
	var last := tiles.get_node(^"9_7") as TextureRect
	assert_array([last.position, last.size]).is_equal([Vector2(288, 210), Vector2(32, 30)])
	var run := func() -> void: await transition.run()
	run.call()
	# 1.2 s in 16 steps: the right column's first after one.
	transition.advance(1.2 / 16 * 1.5)
	assert_object(last.texture).is_same(_picture("transitions/black_out05"))
	assert_object(first.texture).is_null()
	assert_float(_veil(transition).a).is_equal(0.0)
	transition.advance(1.2 / 16 * 2)
	assert_object(last.texture).is_same(_picture("transitions/black_out03"))
	assert_object((tiles.get_node(^"8_4") as TextureRect).texture).is_same(
		_picture("transitions/black_out04")
	)
	# The left column's last at the end, then black.
	transition.advance(1.2 / 16 * 12.5)
	assert_array([first.texture, last.texture]).is_equal(
		[_picture("transitions/black_out00"), _picture("transitions/black_out00")]
	)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 1))
	transition.close()


func test_the_fourth_games_trainer_ones_flash_twice_then_a_cell_grows_turns_and_plays() -> void:
	var transition := _opened(&"trainer", 1)
	var spin := transition.get_node(^"Spin") as Control
	assert_int(spin.get_index()).is_less(transition.get_node(transition.veil).get_index())
	var picture := spin.get_node(^"Picture") as TextureRect
	var atlas := picture.texture as AtlasTexture
	(
		assert_array(
			[
				spin.size,
				spin.mouse_filter,
				picture.mouse_filter,
				picture.position,
				picture.size,
				picture.pivot_offset,
			]
		)
		. is_equal(
			[
				Vector2(320, 240),
				Control.MOUSE_FILTER_IGNORE,
				Control.MOUSE_FILTER_IGNORE,
				Vector2(0, 0),
				Vector2(320, 240),
				Vector2(160, 120),
			]
		)
	)
	var drawn := func() -> Array:
		return [
			snappedf(picture.scale.x, 0.0001),
			snappedf(picture.rotation_degrees, 0.0001),
			atlas.atlas,
			atlas.region.position,
		]
	var first := _picture("transitions/diamant_perle_trainer_01")
	var second := _picture("transitions/diamant_perle_trainer_02")
	# Flashed white, then black, in 0.7 s.
	transition.draw_at(0.175)
	assert_array([spin.visible, _veil(transition)]).is_equal([false, Color(1, 1, 1, 180 / 255.0)])
	transition.draw_at(0.525)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 180 / 255.0))
	# Grown, turned (the reference's angle counterclockwise), then its cells.
	transition.draw_at(0.7 + 0.2)
	assert_array([spin.visible, drawn.call(), _veil(transition).a]).is_equal(
		[true, [0.6, 0.0, first, Vector2(0, 0)], 0.0]
	)
	transition.draw_at(0.7 + 0.6)
	assert_array(drawn.call()).is_equal([1.0, 135.0, first, Vector2(0, 0)])
	transition.draw_at(0.7 + 0.85)
	assert_array(drawn.call()).is_equal([1.0, 360.0, first, Vector2(0, 240)])
	transition.draw_at(0.7 + 0.95)
	assert_array(drawn.call()).is_equal([1.0, 360.0, first, Vector2(640, 480)])
	transition.draw_at(0.7 + 1.15)
	assert_array([drawn.call(), _veil(transition).a]).is_equal(
		[[1.0, 360.0, second, Vector2(640, 480)], 0.0]
	)
	transition.draw_at(0.7 + 1.2)
	assert_array([drawn.call(), _veil(transition)]).is_equal(
		[[1.0, 360.0, second, Vector2(640, 720)], Color(0, 0, 0, 1)]
	)
	transition.draw_at(transition.length())
	assert_array(drawn.call()).is_equal([1.0, 360.0, second, Vector2(640, 720)])
	transition.close()
	# The fourth games' own sheets, their cells grown to the screen's width;
	# its second missing, its first's cells kept.
	DirAccess.remove_absolute(
		_world.sandbox.root + "graphics/interface/transitions/heartgold_soulsilver_trainer_02.png"
	)
	transition = _opened(&"trainer", 4)
	picture = transition.get_node(^"Spin/Picture") as TextureRect
	transition.draw_at(0.7 + 0.4)
	(
		assert_array(
			[
				(picture.texture as AtlasTexture).atlas,
				picture.position,
				picture.size,
				picture.scale,
			]
		)
		. is_equal(
			[
				_picture("transitions/heartgold_soulsilver_trainer_01"),
				Vector2(80, 60),
				Vector2(160, 120),
				Vector2(2, 2),
			]
		)
	)
	transition.draw_at(0.7 + 1.15)
	assert_object((picture.texture as AtlasTexture).atlas).is_same(
		_picture("transitions/heartgold_soulsilver_trainer_01")
	)
	transition.close()


func test_diamond_s_gym_leaders_one_shows_its_bar_the_vs_its_mugshot_and_name() -> void:
	var trainer := WgTrainer.new()
	trainer.name = "Roark"
	trainer.vs_bar = ImageTexture.create_from_image(
		Image.create(576, 64, false, Image.FORMAT_RGBA8)
	)
	trainer.mugshot = ImageTexture.create_from_image(
		Image.create(100, 80, false, Image.FORMAT_RGBA8)
	)
	var transition := _opened(&"trainer", 3, trainer)
	var gym := transition.get_node(^"Gym") as Control
	assert_int(gym.get_index()).is_less(transition.get_node(transition.veil).get_index())
	var parts := []
	for child: Node in gym.get_children():
		parts.append(child.name)
	assert_array(parts).is_equal(["Shadow", "Bar", "Vs", "Mugshot", "Name"])
	var shadow := gym.get_node(^"Shadow") as ColorRect
	var bar := gym.get_node(^"Bar") as TextureRect
	var vs := gym.get_node(^"Vs") as TextureRect
	var mugshot := gym.get_node(^"Mugshot") as TextureRect
	var written := gym.get_node(^"Name") as Label
	(
		assert_array(
			[
				gym.size,
				gym.mouse_filter,
				shadow.size,
				shadow.color,
				shadow.mouse_filter,
				bar.texture,
				bar.size,
				bar.mouse_filter,
				vs.texture,
				vs.position,
				vs.pivot_offset,
				mugshot.texture,
				written.text,
			]
		)
		. is_equal(
			[
				Vector2(320, 240),
				Control.MOUSE_FILTER_IGNORE,
				Vector2(320, 240),
				Color(0, 0, 0, 0.5),
				Control.MOUSE_FILTER_IGNORE,
				trainer.vs_bar,
				Vector2(576, 64),
				Control.MOUSE_FILTER_IGNORE,
				_picture("transitions/vs_white"),
				Vector2(24, 64),
				Vector2(40, 30),
				trainer.mugshot,
				"Roark",
			]
		)
	)
	var drawn := func() -> Array:
		return [
			shadow.visible,
			Vector2(snappedf(bar.position.x, 0.01), bar.position.y),
			vs.visible,
			snappedf(vs.scale.x, 0.0001),
			mugshot.position,
			mugshot.modulate,
			written.position.x + written.size.x,
			_veil(transition),
		]
	var dark := Color(0.2, 0.2, 0.2)
	# The bar slides in, then runs left.
	transition.draw_at(0.125)
	assert_array(drawn.call()).is_equal(
		[false, Vector2(160, 64), false, 1.0, Vector2(320, 64), dark, -1.0, Color(1, 1, 1, 0)]
	)
	transition.draw_at(0.375)
	assert_that(bar.position).is_equal(Vector2(-128, 64))
	# The VS beats; the mugshot comes, darkened.
	transition.draw_at(0.825)
	assert_array([vs.visible, snappedf(vs.scale.x, 0.0001)]).is_equal([true, 1.5])
	transition.draw_at(0.975)
	assert_float(snappedf(vs.scale.x, 0.0001)).is_equal(1.5)
	transition.draw_at(1.4)
	assert_array([snappedf(vs.scale.x, 0.0001), mugshot.position, mugshot.modulate]).is_equal(
		[1.0, Vector2(260, 64), dark]
	)
	transition.draw_at(1.675)
	assert_that(mugshot.position).is_equal(Vector2(210, 64))
	# The map darkened, the mugshot lit, a flash; the name slides in.
	transition.draw_at(1.75)
	assert_array([shadow.visible, _veil(transition)]).is_equal([true, Color(1, 1, 1, 1)])
	transition.draw_at(1.85)
	(
		assert_array(drawn.call())
		. is_equal(
			[
				true,
				Vector2(-102.4, 64),
				true,
				1.0,
				Vector2(220, 64),
				Color(1, 1, 1),
				57.0,
				Color(1, 1, 1, 0.7),
			]
		)
	)
	transition.draw_at(2.5)
	assert_array([written.position.x + written.size.x, _veil(transition).a]).is_equal([200.0, 0.0])
	# Its VS still.
	assert_that(vs.position).is_equal(Vector2(24, 64))
	# White, then black.
	transition.draw_at(3.75)
	assert_that(_veil(transition)).is_equal(Color(1, 1, 1, 0.5))
	transition.draw_at(4.1)
	assert_that(_veil(transition)).is_equal(Color(1, 1, 1, 1))
	transition.draw_at(4.25)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 1))
	# Its name on line 100 in color 10, as Studio writes it.
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var written_so := Frame.new(look, _world.services.texts).label(
		gym, Vector2(0, 100), 0, HORIZONTAL_ALIGNMENT_LEFT, 10
	)
	assert_array([written.position.y, written.get_theme_color(&"font_color")]).is_equal(
		[written_so.position.y, written_so.get_theme_color(&"font_color")]
	)
	assert_that(written.get_theme_color(&"font_color")).is_not_equal(
		Frame.new(look, _world.services.texts).color_pair(0)[0]
	)
	transition.close()
	# A trainer without them: neither, the rest plays.
	transition = _opened(&"trainer", 3, WgTrainer.new())
	assert_object((transition.get_node(^"Gym/Bar") as TextureRect).texture).is_null()
	assert_object((transition.get_node(^"Gym/Mugshot") as TextureRect).texture).is_null()
	transition.close()


func test_the_third_games_and_the_frontier_s_trainer_ones_flash_then_go_black_as_a_cave() -> void:
	var faded := []
	for id: int in [5, 6, 7]:
		var transition := _opened(&"trainer", id)
		var cave := transition.get_node(^"Cave") as Control
		var fade := cave.get_node(^"Fade") as TextureRect
		faded.append([fade.texture, fade.position, fade.size, cave.has_node(^"Zoom")])
		transition.close()
	# Each picture the screen's width, in its middle; no map zooming.
	(
		assert_array(faded)
		. is_equal(
			[
				[
					_picture("transitions/ruby_saphir_trainer"),
					Vector2(0, 0),
					Vector2(320, 240),
					false
				],
				[
					_picture("transitions/battle_frontier_vertical"),
					Vector2(0, -120),
					Vector2(320, 480),
					false
				],
				[
					_picture("transitions/battle_frontier_horizontal"),
					Vector2(0, 24),
					Vector2(320, 192),
					false
				],
			]
		)
	)
	# Flashed as the wild ones, then its picture going black in 1 s.
	var transition := _opened(&"trainer", 5)
	var cave := transition.get_node(^"Cave") as Control
	assert_int(cave.get_index()).is_less(transition.get_node(transition.veil).get_index())
	var fading := (cave.get_node(^"Fade") as TextureRect).material as ShaderMaterial
	transition.draw_at(0.125)
	assert_array([cave.visible, _veil(transition)]).is_equal([false, Color(1, 1, 1, 180 / 255.0)])
	transition.draw_at(1.5 + 0.5)
	assert_array([cave.visible, fading.get_shader_parameter(&"t"), _veil(transition).a]).is_equal(
		[true, 0.5, 0.0]
	)
	transition.draw_at(1.5 + 1.0)
	assert_array([fading.get_shader_parameter(&"t"), _veil(transition)]).is_equal(
		[1.0, Color(0, 0, 0, 1)]
	)
	transition.close()


func test_the_first_games_trainer_one_goes_black_a_cell_at_a_time() -> void:
	var transition := _opened(&"trainer", 2)
	var cells := transition.get_node(^"Cells") as TextureRect
	# Each pixel of its picture a cell, the screen's width, in its middle.
	assert_array([cells.position, cells.size, cells.texture_filter]).is_equal(
		[Vector2(0, 40), Vector2(320, 160), CanvasItem.TEXTURE_FILTER_NEAREST]
	)
	var run := func() -> void: await transition.run()
	run.call()
	var image := cells.texture.get_image()
	assert_array([image.get_pixel(0, 0).a, image.get_pixel(3, 0).a]).is_equal([0.0, 0.0])
	# Each black once its time passed, 0 to 1 in 2.75 s.
	transition.advance(2.75 * 0.503)
	image = cells.texture.get_image()
	var row := []
	for x in 4:
		row.append(image.get_pixel(x, 0))
	assert_array(row).is_equal([Color.BLACK, Color.BLACK, Color(0, 0, 0, 0), Color.BLACK])
	assert_float(_veil(transition).a).is_equal(0.0)
	# Then black 0.25 s.
	transition.advance(2.75 - 2.75 * 0.503)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 1))
	assert_float(WgStudioBattleTransition.cell_time(Color8(128, 255, 0))).is_equal_approx(
		128.0 / 255.0 + 1.0 / 256.0, 0.00001
	)
	transition.close()


func test_it_is_black_at_its_end_its_time_drifted_or_not() -> void:
	var transition := _opened(&"trainer", 0)
	# Its clock a hair short of the end, it ends all the same.
	transition.draw_at(WgStudioBattleTransition.TILE_SECONDS - 0.00005)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 1))
	transition.close()


func test_a_tile_s_steps_the_right_column_first() -> void:
	var steps := []
	for at: float in [0.0, 0.0625, 0.6, 0.625, 0.99]:
		steps.append(
			[WgStudioBattleTransition.tile_step(at, 9), WgStudioBattleTransition.tile_step(at, 0)]
		)
	assert_array(steps).is_equal([[-1, -1], [5, -1], [0, -1], [0, 5], [0, 0]])


func test_the_fourth_games_gym_leaders_one_runs_its_bar_faster_its_vs_half_and_shaking() -> void:
	var trainer := WgTrainer.new()
	trainer.name = "Morty"
	trainer.vs_bar = ImageTexture.create_from_image(
		Image.create(576, 64, false, Image.FORMAT_RGBA8)
	)
	var transition := _opened(&"trainer", 10, trainer)
	var gym := transition.get_node(^"Gym") as Control
	var bar := gym.get_node(^"Bar") as TextureRect
	var vs := gym.get_node(^"Vs") as TextureRect
	var written := gym.get_node(^"Name") as Label
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var written_so := Frame.new(look, _world.services.texts).label(
		gym, Vector2(0, 105), 0, HORIZONTAL_ALIGNMENT_LEFT, 10
	)
	(
		assert_array([vs.texture, vs.pivot_offset, written.position.y, written.text])
		. is_equal(
			[
				_picture("transitions/vs_red_crossed"),
				Vector2(40, 30),
				written_so.position.y,
				"Morty",
			]
		)
	)
	var shown := func() -> Array:
		return [
			snappedf(bar.position.x, 0.01),
			snappedf(vs.scale.x, 0.0001),
			Vector2(snappedf(vs.position.x, 0.01), snappedf(vs.position.y, 0.01)),
		]
	# Its bar runs 256 left each 0.15 s; its VS beats from once to half,
	# still about (64, 99).
	transition.draw_at(0.325)
	assert_float(snappedf(bar.position.x, 0.01)).is_equal(-128.0)
	transition.draw_at(0.825)
	assert_array(shown.call()).is_equal([-213.33, 0.75, Vector2(24, 69)])
	# Half, shaking 2 each 0.05 s from 1 back.
	transition.draw_at(1.2125)
	assert_array(shown.call()).is_equal([-106.67, 0.5, Vector2(25, 70)])
	transition.draw_at(1.2375)
	assert_array((shown.call() as Array).slice(1)).is_equal([0.5, Vector2(21, 66)])
	assert_that(_veil(transition)).is_equal(Color(1, 1, 1, 0))
	transition.draw_at(4.25)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 1))
	transition.close()


func test_team_rocket_s_one_runs_strobes_opens_the_map_and_passes_its_mugshot_and_name() -> void:
	var trainer := WgTrainer.new()
	trainer.name = "Proton"
	trainer.mugshot = ImageTexture.create_from_image(
		Image.create(100, 80, false, Image.FORMAT_RGBA8)
	)
	var transition := _opened(&"trainer", 11, trainer)
	var rocket := transition.get_node(^"Rocket") as Control
	assert_int(rocket.get_index()).is_less(transition.get_node(transition.veil).get_index())
	var parts := []
	for child: Node in rocket.get_children():
		parts.append(child.name)
	assert_array(parts).is_equal(["Top", "Bottom", "Behind", "Strobes", "Mugshot", "Name"])
	var top := rocket.get_node(^"Top") as ColorRect
	var bottom := rocket.get_node(^"Bottom") as ColorRect
	var behind := rocket.get_node(^"Behind") as Control
	var first := behind.get_node(^"First") as TextureRect
	var second := behind.get_node(^"Second") as TextureRect
	var strobes := rocket.get_node(^"Strobes") as TextureRect
	var mugshot := rocket.get_node(^"Mugshot") as TextureRect
	var written := rocket.get_node(^"Name") as Label
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var written_so := Frame.new(look, _world.services.texts).label(
		rocket, Vector2(0, 198), 0, HORIZONTAL_ALIGNMENT_LEFT, 10
	)
	(
		assert_array(
			[
				rocket.size,
				rocket.mouse_filter,
				top.size,
				top.mouse_filter,
				(top.material as ShaderMaterial).shader.code,
				behind.clip_contents,
				behind.mouse_filter,
				first.texture,
				first.size,
				first.mouse_filter,
				second.texture,
				strobes.texture,
				strobes.size,
				mugshot.texture,
				mugshot.size,
				written.text,
				written.position.y,
			]
		)
		. is_equal(
			[
				Vector2(320, 240),
				Control.MOUSE_FILTER_IGNORE,
				Vector2(320, 120),
				Control.MOUSE_FILTER_IGNORE,
				Rocket.HALF_SHADER,
				true,
				Control.MOUSE_FILTER_IGNORE,
				_picture("transitions/hgss_bg_1"),
				Vector2(320, 240),
				Control.MOUSE_FILTER_IGNORE,
				_picture("transitions/hgss_bg_2"),
				_picture("transitions/hgss_strobes"),
				Vector2(320, 120),
				trainer.mugshot,
				Vector2(140, 112),
				"Proton",
				written_so.position.y,
			]
		)
	)
	var halves := func() -> Array:
		return [
			snappedf(top.position.y, 0.0001),
			snappedf((top.material as ShaderMaterial).get_shader_parameter(&"shift"), 0.0001),
			snappedf(bottom.position.y, 0.0001),
			snappedf((bottom.material as ShaderMaterial).get_shader_parameter(&"shift"), 0.0001),
			snappedf(behind.position.y, 0.0001),
			behind.size.snapped(Vector2(0.0001, 0.0001)),
			snappedf(first.position.y, 0.0001),
		]
	var passing := func() -> Array:
		return [
			mugshot.position.snapped(Vector2(0.0001, 0.0001)),
			snappedf(written.position.x + written.size.x, 0.0001),
		]
	# The strobes run left as it flashes, white then black.
	transition.draw_at(0.125)
	assert_array([strobes.visible, strobes.position.x, _veil(transition)]).is_equal(
		[true, -80.0, Color(1, 1, 1, 180 / 255.0)]
	)
	assert_array(halves.call()).is_equal([0.0, 0.0, 120.0, 0.0, 120.0, Vector2(320, 0), -120.0])
	assert_array(passing.call()).is_equal([Vector2(320, 115), -1.0])
	transition.draw_at(0.375)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 180 / 255.0))
	# The map's halves open on the first background.
	transition.draw_at(0.55)
	assert_array([strobes.visible, _veil(transition)]).is_equal([false, Color(1, 1, 1, 0)])
	assert_array(halves.call()).is_equal(
		[-60.0, 0.25, 180.0, -0.25, 60.0, Vector2(320, 120), -60.0]
	)
	transition.draw_at(0.7)
	assert_array(halves.call()).is_equal([-120.0, 0.5, 240.0, -0.5, 0.0, Vector2(320, 240), 0.0])
	# The second over it; the mugshot and the name come to the middle.
	transition.draw_at(0.95)
	assert_array([second.modulate.a, passing.call()]).is_equal([0.0, [Vector2(320, 115), -1.0]])
	transition.draw_at(1.075)
	assert_array([snappedf(second.modulate.a, 0.0001), passing.call()]).is_equal(
		[0.5, [Vector2(205, 115), 257.0]]
	)
	transition.draw_at(1.25)
	(
		assert_array(
			[
				snappedf(second.modulate.a, 0.0001),
				passing.call(),
				roundf(_veil(transition).a * 100.0)
			]
		)
		. is_equal([1.0, [Vector2(90, 115), 195.0], 70.0])
	)
	transition.draw_at(2.0)
	assert_array([passing.call(), _veil(transition).a]).is_equal([[Vector2(90, 115), 195.0], 0.0])
	# They leave left; white, then black.
	transition.draw_at(2.225)
	assert_array(passing.call()).is_equal([Vector2(-25, 115), 27.0])
	transition.draw_at(2.4)
	assert_array(passing.call()).is_equal([Vector2(-140, 115), -140.0])
	transition.draw_at(2.575)
	assert_that(_veil(transition)).is_equal(Color(1, 1, 1, 0.5))
	transition.draw_at(2.7)
	assert_that(_veil(transition)).is_equal(Color(1, 1, 1, 1))
	transition.draw_at(2.75)
	assert_that(_veil(transition)).is_equal(Color(1, 1, 1, 1))
	transition.draw_at(2.8)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 1))
	transition.close()
