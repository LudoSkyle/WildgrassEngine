extends GdUnitTestSuite

# A battle animation (feature 47): a sheet read as one, cell by cell up to
# its last one not empty; its cells, regions and length; the table naming
# each move's files, its unknown keys reported.


## A sheet of `columns` by `rows` cells of 192, the first `filled` drawn.
static func _sheet(columns: int, rows: int, filled: int) -> ImageTexture:
	var image := Image.create(192 * columns, 192 * rows, false, Image.FORMAT_RGBA8)
	for at in filled:
		@warning_ignore("integer_division")
		var corner := Vector2i(at % columns, at / columns) * 192
		image.set_pixelv(corner + Vector2i(96, 96), Color.WHITE)
	return ImageTexture.create_from_image(image)


func test_a_sheet_plays_each_cell_up_to_its_last_one_drawn() -> void:
	var animation := WgBattleAnimation.from_sheet(_sheet(5, 2, 7))
	assert_int(animation.frames.size()).is_equal(7)
	assert_float(animation.length()).is_equal_approx(7 / 20.0, 0.0001)
	for at in 7:
		assert_int(animation.cells_in(at)).is_equal(1)
		var cell := animation.frames[at]
		assert_int(int(cell[WgBattleAnimation.PATTERN])).is_equal(at)
		assert_int(int(cell[WgBattleAnimation.FOCUS])).is_equal(WgBattleAnimation.Focus.TARGET)
		assert_float(cell[WgBattleAnimation.OPACITY]).is_equal(1.0)
		# Half its size, as the reference draws a cell at its usual zoom.
		assert_float(cell[WgBattleAnimation.ZOOM_X]).is_equal(0.5)
		assert_float(cell[WgBattleAnimation.ZOOM_Y]).is_equal(0.5)
	assert_int(animation.cells_in(7)).is_equal(0)
	assert_int(animation.cells_in(-1)).is_equal(0)


func test_a_sheet_keeps_an_empty_cell_before_a_drawn_one() -> void:
	var image := Image.create(192 * 3, 192, false, Image.FORMAT_RGBA8)
	image.set_pixel(10, 10, Color.RED)
	image.set_pixel(192 * 2 + 10, 10, Color.RED)
	var animation := WgBattleAnimation.from_sheet(ImageTexture.create_from_image(image))
	assert_int(animation.frames.size()).is_equal(3)


func test_an_empty_sheet_plays_its_first_cell_and_none_without_a_sheet() -> void:
	assert_int(WgBattleAnimation.from_sheet(_sheet(3, 1, 0)).frames.size()).is_equal(1)
	assert_object(WgBattleAnimation.from_sheet(null)).is_null()
	assert_object(WgBattleAnimation.from_sheet(_sheet(1, 1, 1), 0, Vector2i.ZERO)).is_null()


func test_a_sheet_played_on_its_user_and_at_another_rate() -> void:
	var animation := WgBattleAnimation.from_sheet(
		_sheet(2, 1, 2), WgBattleAnimation.Focus.USER, Vector2i(96, 192), 10.0
	)
	assert_int(animation.frames.size()).is_equal(4)
	assert_float(animation.length()).is_equal_approx(0.4, 0.0001)
	assert_int(int(animation.frames[0][WgBattleAnimation.FOCUS])).is_equal(
		WgBattleAnimation.Focus.USER
	)


func test_a_cell_s_region_goes_left_to_right_then_down() -> void:
	var animation := WgBattleAnimation.from_sheet(_sheet(5, 2, 10))
	assert_object(animation.region_of(0)).is_equal(Rect2(0, 0, 192, 192))
	assert_object(animation.region_of(4)).is_equal(Rect2(768, 0, 192, 192))
	assert_object(animation.region_of(6)).is_equal(Rect2(192, 192, 192, 192))
	assert_bool(animation.region_of(-1).has_area()).is_false()
	assert_bool(WgBattleAnimation.new().region_of(0).has_area()).is_false()


func test_a_sheet_of_set_columns_goes_down_after_them_whatever_its_width() -> void:
	var animation := WgBattleAnimation.from_sheet(_sheet(7, 2, 10))
	assert_object(animation.region_of(5)).is_equal(Rect2(960, 0, 192, 192))
	animation.columns = 5
	assert_object(animation.region_of(5)).is_equal(Rect2(0, 192, 192, 192))
	assert_object(animation.region_of(9)).is_equal(Rect2(768, 192, 192, 192))


func test_no_frame_rate_has_no_length() -> void:
	var animation := WgBattleAnimation.from_sheet(_sheet(1, 1, 1))
	animation.fps = 0.0
	assert_float(animation.length()).is_equal(0.0)


func test_a_cell_s_numbers() -> void:
	var cell := WgBattleAnimation.cell_of(3, Vector2(4, -5), WgBattleAnimation.Focus.SCREEN)
	assert_array(Array(cell)).is_equal(
		[3.0, 4.0, -5.0, 1.0, 1.0, 0.0, 0.0, 1.0, 0.0, float(WgBattleAnimation.Focus.SCREEN)]
	)
	assert_int(cell.size()).is_equal(WgBattleAnimation.CELL_FIELDS)


func test_the_table_names_each_part_s_file() -> void:
	var table := WgBattleAnimationsConfig.new()
	table.moves = {"tackle": {"target": "hit.png", "sound": "tackle"}}
	assert_str(table.file_of(&"tackle", "target")).is_equal("hit.png")
	assert_str(table.file_of(&"tackle", "sound")).is_equal("tackle")
	assert_str(table.file_of(&"tackle", "user")).is_empty()
	assert_str(table.file_of(&"ember", "target")).is_empty()


func test_the_table_reports_a_row_not_an_object_and_an_unknown_key() -> void:
	var table := WgBattleAnimationsConfig.new()
	table.moves = {"tackle": "hit.png", "ember": {"target": "fire.png", "colour": "red"}}
	var problems := table._validate()
	assert_array(Array(problems)).is_equal(
		["moves.tackle must be an object; left out", "moves.ember: unknown key 'colour'"]
	)
	assert_bool(table.moves.has("tackle")).is_false()
	assert_str(table.file_of(&"ember", "target")).is_equal("fire.png")


static func _move(type: StringName, category: WgMove.Category) -> WgMove:
	var move := WgMove.new()
	move.type = type
	move.category = category
	return move


func test_a_move_with_no_row_plays_its_type_and_category_s_default_else_its_category_s() -> void:
	var table := WgBattleAnimationsConfig.new()
	table.moves = {"ember": {"user": "lunge.png"}, "splash": {}}
	table.defaults = {
		"fire_special": {"target": "flame.png", "sound": "burn"},
		"special": {"target": "ray.png"},
		"physical": {"target": "hit.png"},
	}
	var fire := _move(&"fire", WgMove.Category.SPECIAL)
	assert_str(table.file_of(&"new_fire", "target", fire)).is_equal("flame.png")
	assert_str(table.file_of(&"new_fire", "sound", fire)).is_equal("burn")
	var punch := _move(&"fire", WgMove.Category.PHYSICAL)
	assert_str(table.file_of(&"new_punch", "target", punch)).is_equal("hit.png")
	# The row found is read whole: a category's fills nothing in a type's.
	table.defaults["special"] = {"target": "ray.png", "user": "aim.png"}
	assert_str(table.file_of(&"new_fire", "user", fire)).is_empty()
	var water := _move(&"water", WgMove.Category.SPECIAL)
	assert_str(table.file_of(&"new_water", "target", water)).is_equal("ray.png")
	# A status move has the hit of no other category.
	var glow := _move(&"fire", WgMove.Category.STATUS)
	assert_str(table.file_of(&"new_glow", "target", glow)).is_empty()
	table.defaults["status"] = {"user": "glow.png"}
	assert_str(table.file_of(&"new_glow", "user", glow)).is_equal("glow.png")
	# A move's own row is read whole too, an empty one playing nothing.
	assert_str(table.file_of(&"ember", "target", fire)).is_empty()
	assert_str(table.file_of(&"splash", "target", fire)).is_empty()
	# Without its data, none.
	assert_str(table.file_of(&"new_fire", "target")).is_empty()


func test_the_defaults_report_a_row_not_an_object_an_unknown_key_and_no_category() -> void:
	var table := WgBattleAnimationsConfig.new()
	table.defaults = {
		"physical": "hit.png",
		"dark_matter_special": {"target": "ray.png", "colour": "red"},
		"fire": {"target": "flame.png"},
	}
	(
		assert_array(Array(table._validate()))
		. is_equal(
			[
				"defaults.physical must be an object; left out",
				"defaults.dark_matter_special: unknown key 'colour'",
				"defaults.fire: ends with no category (physical, special, status)",
			]
		)
	)
	assert_bool(table.defaults.has("physical")).is_false()


func test_the_other_tables_name_a_file_and_the_player_s_side_its_back_one() -> void:
	var table := WgBattleAnimationsConfig.new()
	table.statuses = {"sleep": "sleep.png", "sleep_back": "sleep_back.png", "burn": "burn.png"}
	table.weathers = {"rain": "rain.png"}
	assert_str(table.file_for(&"statuses", &"sleep")).is_equal("sleep.png")
	assert_str(table.file_for(&"statuses", &"sleep", true)).is_equal("sleep_back.png")
	assert_str(table.file_for(&"statuses", &"burn", true)).is_equal("burn.png")
	assert_str(table.file_for(&"statuses", &"freeze")).is_empty()
	assert_str(table.file_for(&"weathers", &"rain")).is_equal("rain.png")
	# Not one of its tables.
	table.moves = {"tackle": {"target": "hit.png"}}
	assert_str(table.file_for(&"moves", &"tackle")).is_empty()


func test_the_other_tables_report_a_name_not_a_file() -> void:
	var table := WgBattleAnimationsConfig.new()
	table.stats = {"rise": "up.png", "fall": 3}
	table.effects = {"flinch": {"file": "flinch.png"}}
	var problems := table._validate()
	assert_array(Array(problems)).is_equal(
		["stats.fall must name a file; left out", "effects.flinch must name a file; left out"]
	)
	assert_bool(table.stats.has("fall")).is_false()
	assert_bool(table.effects.is_empty()).is_true()
	assert_str(table.file_for(&"stats", &"rise")).is_equal("up.png")
