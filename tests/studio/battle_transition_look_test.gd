extends GdUnitTestSuite

# Studio's transition into a battle (feature 33, step 9), drawn over the
# map as the reference's, by its id: the first games' wild one, its second
# and fourth games' with their own sheet, its third and fourth games' map
# split in lines, their caves' pictures going black, the sea's map
# waving, the fifth generation's pinched then zoomed; the first games'
# trainer one, its third games' and the Battle Frontier's going black as a cave,
# its fourth games' a cell grown, turned, then its sheets played, Red's
# a ball then Crystal's sheet, the fifth generation's zoomed then pinched,
# the sixth generation's; an id it does not know, its kind's default.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const Sea := preload("res://addons/wildgrass/studio/look/studio_transition_sea.gd")
const Pinch := preload("res://addons/wildgrass/studio/look/studio_transition_pinch.gd")
const Spin := preload("res://addons/wildgrass/studio/look/studio_transition_spin.gd")
const SCENE := "res://addons/wildgrass/studio/look/studio_battle_transition.tscn"

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)
	var folder := _world.sandbox.root + "graphics/interface/transitions/"
	DirAccess.make_dir_recursive_absolute(folder)
	Image.create(200, 45, false, Image.FORMAT_RGBA8).save_png(folder + "rby_wild.png")
	# Each sheet its own cells: 20 × 20, 40 × 30, 64 × 48, 80 × 60.
	for sheet: Array in [
		["gold_wild", 200, 60],
		["crystal_wild", 400, 90],
		["heartgold_soulsilver_wild", 640, 144],
		["heartgold_soulsilver_cave_wild", 800, 180],
	]:
		Image.create(sheet[1], sheet[2], false, Image.FORMAT_RGBA8).save_png(
			folder + sheet[0] + ".png"
		)
	for step in 6:
		Image.create(32, 32 + step, false, Image.FORMAT_RGBA8).save_png(
			folder + "black_out%02d.png" % step
		)
	# The first games' trainer one: 4 × 2 cells, each its time to go black
	# in its red, then its green.
	var cells := Image.create(4, 2, false, Image.FORMAT_RGB8)
	cells.fill(Color8(255, 0, 0))
	cells.set_pixel(0, 0, Color8(0, 0, 0))
	cells.set_pixel(1, 0, Color8(128, 0, 0))
	cells.set_pixel(2, 0, Color8(128, 255, 0))
	cells.set_pixel(3, 0, Color8(64, 0, 0))
	cells.save_png(folder + "rby_trainer.png")
	Image.create(320, 240, false, Image.FORMAT_RGBA8).save_png(folder + "black_screen.png")
	Image.create(320, 320, false, Image.FORMAT_RGBA8).save_png(folder + "pokeball_gold.png")
	Image.create(512, 384, false, Image.FORMAT_RGBA8).save_png(folder + "ruby_saphir_wild.png")
	Image.create(512, 512, false, Image.FORMAT_RGBA8).save_png(folder + "diamant_perle_wild.png")
	# Diamond's cells 320 × 240, the fourth games' 160 × 120.
	for sheet: String in ["diamant_perle_trainer_01", "diamant_perle_trainer_02"]:
		Image.create(960, 960, false, Image.FORMAT_RGBA8).save_png(folder + sheet + ".png")
	for sheet: String in ["heartgold_soulsilver_trainer_01", "heartgold_soulsilver_trainer_02"]:
		Image.create(480, 480, false, Image.FORMAT_RGBA8).save_png(folder + sheet + ".png")
	for shaded: Array in [
		["ruby_saphir_trainer", 512, 384],
		["battle_frontier_vertical", 384, 576],
		["battle_frontier_horizontal", 640, 384],
	]:
		Image.create(shaded[1], shaded[2], false, Image.FORMAT_RGBA8).save_png(
			folder + shaded[0] + ".png"
		)
	for sea: Array in [
		["heartgold_soulsilver_sea_wild_01", 320, 240],
		["heartgold_soulsilver_sea_wild_02", 160, 160],
		["diamant_perle_sea_wild", 512, 512],
	]:
		Image.create(sea[1], sea[2], false, Image.FORMAT_RGBA8).save_png(folder + sea[0] + ".png")
	_world.screens.set_scene(&"battle_transition", SCENE)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _picture(picture_name: String) -> Texture2D:
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	return Look.picture(look, look.interface_folder, picture_name)


## The transition opened for a battle of `kind` whose id is `id`.
func _opened(kind: StringName, id: int) -> WgStudioBattleTransition:
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.setup.kind = kind
	battle.setup.transition = id
	return _world.screens.open(&"battle_transition", {"battle": battle}) as WgStudioBattleTransition


## The transition's veil, its colour with its alpha.
func _veil(transition: WgBattleTransition) -> Color:
	var veil := transition.get_node(transition.veil) as ColorRect
	return Color(veil.color, veil.color.a * veil.modulate.a)


func test_its_id_s_else_its_kind_s_default() -> void:
	var styles := []
	for chosen: Array in [
		[&"wild", 0],
		[&"wild", 1],
		[&"wild", 2],
		[&"wild", 3],
		[&"wild", 4],
		[&"wild", 5],
		[&"wild", 6],
		[&"wild", 7],
		[&"wild", 8],
		[&"wild", 9],
		[&"wild", 10],
		[&"wild", 11],
		[&"wild", 12],
		[&"wild", 99],
		[&"trainer", 0],
		[&"trainer", 1],
		[&"trainer", 2],
		[&"trainer", 4],
		[&"trainer", 5],
		[&"trainer", 6],
		[&"trainer", 7],
		[&"trainer", 8],
		[&"trainer", 9],
		[&"trainer", 99],
	]:
		var transition := _opened(chosen[0], chosen[1])
		styles.append([transition.style(), transition.length()])
		transition.close()
	assert_array(styles).is_equal(
		[
			[&"first_wild", 2.25],
			[&"gold_wild", 2.75],
			[&"crystal_wild", 2.25],
			[&"ruby_wild", 2.45],
			[&"diamond_wild", 2.45],
			[&"heartgold_wild", 3.25],
			[&"heartgold_cave_wild", 3.25],
			[&"heartgold_sea_wild", 3.25],
			[&"black_white_wild", 2.75],
			[&"diamond_cave_wild", 2.75],
			[&"ruby_cave_wild", 2.75],
			[&"black_white_sea_wild", 3.25],
			[&"diamond_sea_wild", 3.25],
			[&"first_wild", 2.25],
			[&"sixth_trainer", 1.2],
			[&"diamond_trainer", 2.15],
			[&"first_trainer", 3.0],
			[&"heartgold_trainer", 2.15],
			[&"ruby_trainer", 2.75],
			[&"frontier_vertical_trainer", 2.75],
			[&"frontier_horizontal_trainer", 2.75],
			[&"red_trainer", 2.75],
			[&"black_white_trainer", 1.75],
			[&"first_trainer", 3.0]
		]
	)


func test_its_second_and_fourth_games_wild_ones_play_their_own_sheet() -> void:
	var sheets := []
	for chosen: Array in [
		[1, "gold_wild"],
		[2, "crystal_wild"],
		[5, "heartgold_soulsilver_wild"],
		[6, "heartgold_soulsilver_cave_wild"],
	]:
		var transition := _opened(&"wild", chosen[0])
		var sheet := transition.get_node(^"Sheet") as TextureRect
		assert_object((sheet.texture as AtlasTexture).atlas).is_same(
			_picture("transitions/" + chosen[1])
		)
		sheets.append([sheet.position, sheet.size])
		transition.close()
	# The screen's width, in its middle.
	(
		assert_array(sheets)
		. is_equal(
			[
				[Vector2(0, -40), Vector2(320, 320)],
				[Vector2(0, 0), Vector2(320, 240)],
				[Vector2(0, 0), Vector2(320, 240)],
				[Vector2(0, 0), Vector2(320, 240)],
			]
		)
	)
	# The fourth games' cells in 1.5 s: half of them 0.75 s in, then black.
	var fourth := _opened(&"wild", 5)
	fourth.draw_at(1.5 + 0.75)
	var region := ((fourth.get_node(^"Sheet") as TextureRect).texture as AtlasTexture).region
	assert_that(region).is_equal(Rect2(320, 48, 64, 48))
	assert_float(_veil(fourth).a).is_equal(0.0)
	fourth.draw_at(3.0)
	assert_that(_veil(fourth)).is_equal(Color(0, 0, 0, 1))
	fourth.close()


func test_a_sheet_s_cell_is_the_nearest_to_the_time_passed() -> void:
	var transition := _opened(&"wild", 0)
	var atlas := (transition.get_node(^"Sheet") as TextureRect).texture as AtlasTexture
	# Its 30 cells in 0.5 s: 0.01 of the way, the first; 0.02, the second;
	# 0.99, the last.
	var shown := []
	for at: float in [0.01, 0.02, 0.5, 0.97, 0.99]:
		transition.draw_at(1.5 + 0.5 * at)
		shown.append(atlas.region.position)
	# Black over its last at its end.
	transition.draw_at(transition.length())
	shown.append(atlas.region.position)
	(
		assert_array(shown)
		. is_equal(
			[
				Vector2(0, 0),
				Vector2(20, 0),
				Vector2(100, 15),
				Vector2(160, 30),
				Vector2(180, 30),
				Vector2(180, 30),
			]
		)
	)
	transition.close()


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


func test_the_first_games_wild_one_flashes_then_its_sheet_then_black() -> void:
	var transition := _opened(&"wild", 0)
	var sheet := transition.get_node(^"Sheet") as TextureRect
	# Under the veil, the whole screen: its cells 20 × 15, 16 times bigger.
	assert_int(sheet.get_index()).is_less(transition.get_node(transition.veil).get_index())
	assert_array([sheet.position, sheet.size]).is_equal([Vector2(0, 0), Vector2(320, 240)])
	assert_object((sheet.texture as AtlasTexture).atlas).is_same(_picture("transitions/rby_wild"))
	var done := [false]
	var run := func() -> void:
		await transition.run()
		done[0] = true
	run.call()
	# A white flash at its strongest, then a black one; 180 of 255.
	transition.advance(0.125)
	assert_that(_veil(transition)).is_equal(Color(1, 1, 1, 180 / 255.0))
	assert_bool(sheet.visible).is_false()
	transition.advance(0.25)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 180 / 255.0))
	# Between them, none.
	transition.advance(0.125)
	assert_float(_veil(transition).a).is_equal(0.0)
	# Its cells in order in 0.5 s, the row's next after the tenth.
	transition.advance(1.0 + 0.5 / 30 * 11.5)
	assert_bool(sheet.visible).is_true()
	assert_float(_veil(transition).a).is_equal(0.0)
	assert_that((sheet.texture as AtlasTexture).region).is_equal(Rect2(20, 15, 20, 15))
	transition.advance(0.5 / 30 * 18)
	assert_that((sheet.texture as AtlasTexture).region).is_equal(Rect2(180, 30, 20, 15))
	assert_float(_veil(transition).a).is_equal(0.0)
	# Then black, 0.25 s more, its last cell under it.
	transition.advance(0.5 / 30)
	assert_that((sheet.texture as AtlasTexture).region).is_equal(Rect2(180, 30, 20, 15))
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 1))
	assert_bool(done[0]).is_false()
	transition.advance(0.25)
	assert_bool(done[0]).is_true()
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


func test_the_third_and_fourth_games_wild_ones_split_the_map_in_lines() -> void:
	var splits := []
	for id: int in [3, 4]:
		var transition := _opened(&"wild", id)
		var split := transition.get_node(^"Split") as TextureRect
		var material := split.material as ShaderMaterial
		(
			splits
			. append(
				[
					material.get_shader_parameter(&"lines"),
					material.get_shader_parameter(&"band"),
					split.texture,
				]
			)
		)
		transition.close()
	# Lines one by one, or by six, over the black picture.
	var black := _picture("transitions/black_screen")
	assert_array(splits).is_equal([[240.0, 1, black], [240.0, 6, black]])
	var transition := _opened(&"wild", 3)
	var split := transition.get_node(^"Split") as TextureRect
	assert_int(split.get_index()).is_less(transition.get_node(transition.veil).get_index())
	assert_array([split.position, split.size]).is_equal([Vector2.ZERO, Vector2(320, 240)])
	var shift := func() -> float:
		return (split.material as ShaderMaterial).get_shader_parameter(&"shift")
	# Unseen while it flashes as the first games'.
	transition.draw_at(1.4)
	assert_bool(split.visible).is_false()
	# Then the lines go in 0.7 s, then black 0.25 s.
	transition.draw_at(1.5 + 0.35)
	assert_array([split.visible, _veil(transition).a]).is_equal([true, 0.0])
	assert_float(shift.call()).is_equal_approx(0.5, 0.0001)
	transition.draw_at(1.5 + 0.7)
	assert_array([shift.call(), _veil(transition)]).is_equal([1.0, Color(0, 0, 0, 1)])
	transition.draw_at(2.45)
	assert_float(shift.call()).is_equal(1.0)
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


func test_the_third_and_fourth_games_cave_ones_go_black_as_their_picture_says() -> void:
	var caves := []
	for id: int in [10, 9]:
		var transition := _opened(&"wild", id)
		var cave := transition.get_node(^"Cave") as Control
		var fade := cave.get_node(^"Fade") as TextureRect
		caves.append([fade.texture, fade.position, fade.size, cave.has_node(^"Zoom")])
		transition.close()
	# Each picture the screen's width, in its middle; the fourth games' map
	# zooming.
	(
		assert_array(caves)
		. is_equal(
			[
				[_picture("transitions/ruby_saphir_wild"), Vector2(0, 0), Vector2(320, 240), false],
				[
					_picture("transitions/diamant_perle_wild"),
					Vector2(0, -40),
					Vector2(320, 320),
					true
				],
			]
		)
	)
	var transition := _opened(&"wild", 9)
	var cave := transition.get_node(^"Cave") as Control
	assert_int(cave.get_index()).is_less(transition.get_node(transition.veil).get_index())
	var zoom := cave.get_node(^"Zoom") as ColorRect
	assert_int(zoom.get_index()).is_less(cave.get_node(^"Fade").get_index())
	assert_vector(zoom.size).is_equal(Vector2(320, 240))
	var drawn := func() -> Array:
		return [
			(
				((cave.get_node(^"Fade") as TextureRect).material as ShaderMaterial)
				. get_shader_parameter(&"t")
			),
			(zoom.material as ShaderMaterial).get_shader_parameter(&"zoom"),
		]
	# Unseen while it flashes; then 0 to 1, the map once to three times, in
	# 1 s; then black 0.25 s.
	transition.draw_at(1.4)
	assert_bool(cave.visible).is_false()
	transition.draw_at(1.5 + 0.5)
	assert_array([cave.visible, drawn.call(), _veil(transition).a]).is_equal(
		[true, [0.5, 2.0], 0.0]
	)
	transition.draw_at(2.5)
	assert_array([drawn.call(), _veil(transition)]).is_equal([[1.0, 3.0], Color(0, 0, 0, 1)])
	transition.draw_at(2.75)
	assert_array(drawn.call()).is_equal([1.0, 3.0])
	transition.close()


func test_the_fourth_games_sea_one_bubbles_rise_then_a_wave_and_black() -> void:
	var transition := _opened(&"wild", 7)
	var sea := transition.get_node(^"Sea") as Control
	assert_int(sea.get_index()).is_less(transition.get_node(transition.veil).get_index())
	# The map swaying, under the bubbles, the wave and black, each the
	# screen's width.
	var names := []
	for child in sea.get_children():
		names.append(child.name)
	assert_array(names).is_equal([&"Map", &"Bubbles", &"Wave", &"Black"])
	var map := sea.get_node(^"Map") as ColorRect
	var bubbles := sea.get_node(^"Bubbles") as TextureRect
	var wave := sea.get_node(^"Wave") as TextureRect
	var black := sea.get_node(^"Black") as TextureRect
	(
		assert_array(
			[
				(map.material as ShaderMaterial).shader.code,
				map.size,
				bubbles.texture,
				bubbles.size,
				wave.texture,
				wave.size,
				black.texture,
			]
		)
		. is_equal(
			[
				Sea.SWAY_SHADER,
				Vector2(320, 240),
				_picture("transitions/heartgold_soulsilver_sea_wild_01"),
				Vector2(320, 240),
				_picture("transitions/heartgold_soulsilver_sea_wild_02"),
				Vector2(320, 320),
				_picture("transitions/black_screen"),
			]
		)
	)
	var time := func() -> float:
		return (map.material as ShaderMaterial).get_shader_parameter(&"time")
	transition.draw_at(1.4)
	assert_bool(sea.visible).is_false()
	# The bubbles from under the screen; the wave and black from 0.5 s.
	transition.draw_at(1.5 + 0.3)
	(
		assert_array([sea.visible, bubbles.position, wave.visible, black.visible, wave.position.y])
		. is_equal([true, Vector2(-10, 240 - 96), false, false, 240.0])
	)
	transition.draw_at(1.5 + 0.75)
	assert_float(time.call()).is_equal_approx(2.5, 0.0001)
	assert_float(bubbles.position.y).is_equal_approx(0.0, 0.0001)
	assert_array([wave.visible, black.visible]).is_equal([true, true])
	assert_float(wave.position.y).is_equal_approx(120.0, 0.0001)
	assert_float(black.position.y).is_equal_approx(440.0, 0.0001)
	assert_float(_veil(transition).a).is_equal(0.0)
	# Over the screen at the end, black under the wave; then black.
	transition.draw_at(1.5 + 1.5)
	assert_array([bubbles.position.y, wave.position.y, black.position.y]).is_equal(
		[-240.0, -240.0, 80.0]
	)
	assert_float(time.call()).is_equal(5.0)
	assert_that(_veil(transition)).is_equal(Color(0, 0, 0, 1))
	transition.draw_at(3.25)
	assert_float(time.call()).is_equal(5.0)
	transition.close()


func test_the_fourth_games_bubbles_sway_eased_then_a_sine_s_turn_twice() -> void:
	var swaying := []
	for seconds: float in [0.0, 0.15, 0.3, 0.45, 0.75, 1.05, 1.35]:
		swaying.append(snappedf(Sea.bubbles_x(seconds), 0.001))
	var eased := -10.0 * (1.0 - pow(cos(PI / 2.0 * pow(0.5, 1.5)), 5.0))
	assert_array(swaying).is_equal([0.0, snappedf(eased, 0.001), -10.0, 10.0, -30.0, 10.0, -30.0])


func test_diamond_s_sea_one_sways_its_picture_going_black_and_the_fifth_s_ripples() -> void:
	var transition := _opened(&"wild", 12)
	var sea := transition.get_node(^"Sea") as Control
	var fade := sea.get_node(^"Fade") as TextureRect
	var map := sea.get_node(^"Map") as ColorRect
	(
		assert_array(
			[
				sea.get_child_count(),
				(map.material as ShaderMaterial).shader.code,
				fade.texture,
				fade.position,
				fade.size,
			]
		)
		. is_equal(
			[
				2,
				Sea.SWAY_SHADER,
				_picture("transitions/diamant_perle_sea_wild"),
				Vector2(0, -40),
				Vector2(320, 320),
			]
		)
	)
	# Its picture 0 to 2 in 1 s from 0.5 s.
	var t := func() -> float: return (fade.material as ShaderMaterial).get_shader_parameter(&"t")
	transition.draw_at(1.5 + 0.3)
	assert_float(t.call()).is_equal(0.0)
	transition.draw_at(1.5 + 0.5)
	assert_float(t.call()).is_equal(0.0)
	transition.draw_at(1.5 + 1.0)
	assert_float(t.call()).is_equal_approx(1.0, 0.0001)
	transition.draw_at(1.5 + 1.5)
	assert_float(t.call()).is_equal(2.0)
	transition.close()
	var fifth := _opened(&"wild", 11)
	var rippled := fifth.get_node(^"Sea") as Control
	(
		assert_array(
			[
				rippled.get_child_count(),
				((rippled.get_node(^"Map") as ColorRect).material as ShaderMaterial).shader.code,
			]
		)
		. is_equal([1, Sea.RIPPLE_SHADER])
	)
	fifth.close()


func test_the_fifth_generation_s_wild_one_pinches_the_map_then_zooms_it() -> void:
	var transition := _opened(&"wild", 8)
	var pinch := transition.get_node(^"Pinch") as ColorRect
	assert_int(pinch.get_index()).is_less(transition.get_node(transition.veil).get_index())
	(
		assert_array(
			[pinch.size, pinch.mouse_filter, (pinch.material as ShaderMaterial).shader.code]
		)
		. is_equal([Vector2(320, 240), Control.MOUSE_FILTER_IGNORE, Pinch.PINCH_SHADER])
	)
	var drawn := func() -> Array:
		var shown := []
		for parameter: StringName in [&"radius", &"strength", &"fall", &"zoom"]:
			shown.append(
				snappedf((pinch.material as ShaderMaterial).get_shader_parameter(parameter), 0.0001)
			)
		return shown
	transition.draw_at(1.4)
	assert_bool(pinch.visible).is_false()
	# Pinched in 0.6 s, then zoomed in 0.4 s; then black.
	transition.draw_at(1.5 + 0.3)
	assert_array([pinch.visible, drawn.call(), _veil(transition).a]).is_equal(
		[true, [0.25, 0.75, 0.75, 1.0], 0.0]
	)
	transition.draw_at(1.5 + 0.8)
	assert_array(drawn.call()).is_equal([0.5, 0.5, 1.0, 2.0])
	transition.draw_at(1.5 + 1.0)
	assert_array([drawn.call(), _veil(transition)]).is_equal(
		[[0.5, 0.5, 1.0, 3.0], Color(0, 0, 0, 1)]
	)
	transition.draw_at(2.75)
	assert_array(drawn.call()).is_equal([0.5, 0.5, 1.0, 3.0])
	assert_array(Pinch.pinch_at(-0.1)).is_equal([0.0, 1.0, 0.5, 1.0])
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


func test_without_its_pictures_it_still_goes_black() -> void:
	var folder := _world.sandbox.root + "graphics/interface/transitions/"
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	for chosen: Array in [
		[&"wild", 0],
		[&"wild", 3],
		[&"wild", 7],
		[&"wild", 10],
		[&"wild", 12],
		[&"trainer", 0],
		[&"trainer", 1],
		[&"trainer", 2],
		[&"trainer", 8],
	]:
		var kind: StringName = chosen[0]
		var transition := _opened(kind, chosen[1])
		var run := func() -> void: await transition.run()
		run.call()
		transition.advance(transition.length())
		assert_that(_veil(transition)).override_failure_message(kind).is_equal(Color(0, 0, 0, 1))
		assert_object((transition.get_node(^"Sheet") as TextureRect).texture).is_null()
		# No sheet to grow or turn.
		var spun := transition.get_node_or_null(^"Spin/Picture") as TextureRect
		if spun != null:
			assert_that(spun.scale).is_equal(Vector2.ONE)
		# The split over plain black.
		var split := transition.get_node_or_null(^"Split") as TextureRect
		if split != null:
			assert_that(split.texture.get_image().get_pixel(0, 0)).is_equal(Color.BLACK)
		transition.close()


func test_a_tile_s_steps_the_right_column_first() -> void:
	var steps := []
	for at: float in [0.0, 0.0625, 0.6, 0.625, 0.99]:
		steps.append(
			[WgStudioBattleTransition.tile_step(at, 9), WgStudioBattleTransition.tile_step(at, 0)]
		)
	assert_array(steps).is_equal([[-1, -1], [5, -1], [0, -1], [0, 5], [0, 0]])


func test_its_pictures_are_read_as_the_game_starts() -> void:
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	WgStudioBattleTransition._prepare(_world.services)
	var keys := look.built.keys()
	for picture_name: String in [
		"rby_wild",
		"gold_wild",
		"crystal_wild",
		"heartgold_soulsilver_wild",
		"heartgold_soulsilver_cave_wild",
		"rby_trainer",
		"pokeball_gold",
		"diamant_perle_trainer_01",
		"diamant_perle_trainer_02",
		"heartgold_soulsilver_trainer_01",
		"heartgold_soulsilver_trainer_02",
		"black_screen",
		"ruby_saphir_wild",
		"diamant_perle_wild",
		"diamant_perle_sea_wild",
		"ruby_saphir_trainer",
		"battle_frontier_vertical",
		"battle_frontier_horizontal",
		"heartgold_soulsilver_sea_wild_01",
		"heartgold_soulsilver_sea_wild_02",
		"black_out00",
		"black_out01",
		"black_out02",
		"black_out03",
		"black_out04",
		"black_out05"
	]:
		(
			assert_bool(
				keys.has(
					(
						"picture "
						+ look.interface_folder.path_join("transitions/%s.png" % picture_name)
					)
				)
			)
			. override_failure_message(picture_name)
			. is_true()
		)


func test_the_importer_copies_the_transitions_pictures() -> void:
	var sample := _world.sandbox.root + "graphics/transitions/"
	DirAccess.make_dir_recursive_absolute(sample + "spritesheets")
	for sheet: String in [
		"rby_wild",
		"gold_wild",
		"crystal_wild",
		"heartgold_soulsilver_wild",
		"heartgold_soulsilver_cave_wild",
		"diamant_perle_trainer_01",
		"diamant_perle_trainer_02",
		"heartgold_soulsilver_trainer_01",
		"heartgold_soulsilver_trainer_02",
	]:
		Image.create(400, 90, false, Image.FORMAT_RGBA8).save_png(
			sample + "spritesheets/" + sheet + ".png"
		)
	for step in 6:
		Image.create(32, 32, false, Image.FORMAT_RGBA8).save_png(
			sample + "black_out%02d.png" % step
		)
	Image.create(320, 240, false, Image.FORMAT_RGBA8).save_png(sample + "black_screen.png")
	Image.create(32, 32, false, Image.FORMAT_RGBA8).save_png(sample + "pokeball_gold.png")
	DirAccess.make_dir_recursive_absolute(sample + "shaders")
	DirAccess.make_dir_recursive_absolute(sample + "assets")
	for asset: String in ["heartgold_soulsilver_sea_wild_01", "heartgold_soulsilver_sea_wild_02"]:
		Image.create(32, 32, false, Image.FORMAT_RGBA8).save_png(sample + "assets/%s.png" % asset)
	for shaded: String in [
		"rby_trainer",
		"ruby_saphir_wild",
		"diamant_perle_wild",
		"diamant_perle_sea_wild",
		"ruby_saphir_trainer",
		"battle_frontier_vertical",
		"battle_frontier_horizontal",
	]:
		Image.create(40, 30, false, Image.FORMAT_RGB8).save_png(sample + "shaders/%s.png" % shaded)
	for vs_picture: String in ["battle_bg", "battle_deg", "battle_halo1", "battle_halo2"]:
		Image.create(32, 32, false, Image.FORMAT_RGBA8).save_png(sample + vs_picture + ".png")
	var importer := StudioMaps.new(_world.sandbox.root + "Data", _world.sandbox.root + "maps")
	importer.config_folder = _world.sandbox.root + "config"
	importer.fonts_folder = _world.sandbox.root + "game/fonts/"
	importer.skins_folder = _world.sandbox.root + "game/skins/"
	importer.interface_folder = _world.sandbox.root + "game/interface/"
	importer.write_look()
	(
		assert_array(
			Array(DirAccess.get_files_at(_world.sandbox.root + "game/interface/transitions/"))
		)
		. contains_exactly_in_any_order(
			[
				"rby_wild.png",
				"gold_wild.png",
				"crystal_wild.png",
				"heartgold_soulsilver_wild.png",
				"heartgold_soulsilver_cave_wild.png",
				"rby_trainer.png",
				"pokeball_gold.png",
				"diamant_perle_trainer_01.png",
				"diamant_perle_trainer_02.png",
				"heartgold_soulsilver_trainer_01.png",
				"heartgold_soulsilver_trainer_02.png",
				"black_screen.png",
				"ruby_saphir_wild.png",
				"diamant_perle_wild.png",
				"diamant_perle_sea_wild.png",
				"ruby_saphir_trainer.png",
				"battle_frontier_vertical.png",
				"battle_frontier_horizontal.png",
				"heartgold_soulsilver_sea_wild_01.png",
				"heartgold_soulsilver_sea_wild_02.png",
				"black_out00.png",
				"black_out01.png",
				"black_out02.png",
				"black_out03.png",
				"black_out04.png",
				"black_out05.png",
				"battle_bg.png",
				"battle_deg.png",
				"battle_halo1.png",
				"battle_halo2.png"
			]
		)
	)
