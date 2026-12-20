extends GdUnitTestSuite

# Studio's mining game: the engine's mining game drawn as the reference
# draws it; pictures made by the test, their sizes Studio's. Time is
# stepped by the test, a frame at a time.

const World := preload("res://tests/support/bag_screen_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const FRAME := 1.0 / 60.0
## A step finer than a frame, to tell each step's second.
const STEP := 0.0025

var _world: World
var _folder: String


func before_test() -> void:
	_world = World.new(self)
	_world.item(&"fire_stone", "Fire Stone", &"medicine", "")
	_world.item(&"star_piece", "Star Piece", &"medicine", "")
	_world.services.mining.first_time = false
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["background", 320, 240],
		["background2", 320, 240],
		["black_background", 320, 240],
		["tiles", 112, 16],
		["crack_begin", 50, 252],
		["cracks", 41, 175],
		["button_anim", 138, 192],
		["iron_hit", 48, 48],
		["pickaxe", 68, 50],
		["pickaxe_sprite", 50, 29],
		["pickaxe_anim", 250, 50],
		["mace", 68, 50],
		["mace_sprite", 54, 32],
		["mace_anim", 250, 50],
		["dynamite", 68, 50],
		["dynamite_sprite", 54, 32],
		["dynamite_anim", 250, 50],
		["items/fire_stone", 16, 16],
		["items/star_piece", 16, 16],
		["items/old_amber", 32, 48],
		["irons/square", 16, 16],
	]:
		_save(picture[0], picture[1], picture[2])
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json("config/look.json", {"interface_folder": _folder})
	_world.screens.set_scene(
		&"mining", "res://addons/wildgrass/studio/look/studio_mining_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _save(picture: String, width: int, height: int) -> void:
	var path := _folder + "mining_game/" + picture + ".png"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	Image.create(width, height, false, Image.FORMAT_RGBA8).save_png(path)


## A wall of `layer` everywhere, the fire stone's one cell at (8, 6), the
## star piece's at (2, 2), an iron at (12, 10).
func _grid(layer := 2) -> WgMiningGrid:
	var grid := WgMiningGrid.new(_world.services.mining.config(), _generators())
	grid.layers.fill(layer)
	grid.items.append(_piece(&"fire_stone", ["x"], Vector2i(8, 6)))
	grid.items.append(_piece(&"star_piece", ["x"], Vector2i(2, 2)))
	grid.irons.append(_piece(&"square", ["x"], Vector2i(12, 10), false))
	return grid


static func _generators() -> Array[RandomNumberGenerator]:
	var made: Array[RandomNumberGenerator] = []
	for index in 4:
		made.append(RandomNumberGenerator.new())
	return made


static func _piece(
	id: StringName, layout: Array, at: Vector2i, item := true, turns := 0
) -> WgMiningPiece:
	var piece := WgMiningPiece.new(id, layout, 3, item)
	piece.turn_to(turns)
	piece.x = at.x
	piece.y = at.y
	piece.placed = true
	return piece


func _open(grid: WgMiningGrid) -> WgStudioMiningScreen:
	var screen := _world.screens.open(&"mining", {"grid": grid}) as WgStudioMiningScreen
	screen.set_process(false)
	return screen


## Opens the game, past its curtain, and reads the ping: the blows may
## start.
func _playing(grid: WgMiningGrid) -> WgStudioMiningScreen:
	var screen := _open(grid)
	screen.advance(1.0)
	screen.advance(1.0)
	_world.write()
	_world.press("ui_accept")
	await get_tree().process_frame
	return screen


static func _frames(screen: WgMiningScreen, count: int) -> void:
	for each in count:
		screen.advance(FRAME)


static func _sprite(screen: WgStudioMiningScreen, path: String) -> TextureRect:
	return screen.part("Playfield/" + path) as TextureRect


## The cut of its sheet `shown` shows, as its corner.
static func _cut(shown: TextureRect) -> Vector2:
	var cut := shown.texture as AtlasTexture
	return cut.region.position if cut != null else -Vector2.ONE


static func _children(node: Node) -> Array[String]:
	var named: Array[String] = []
	for child in node.get_children():
		named.append(str(child.name))
	return named


func test_the_parts_stand_where_the_reference_puts_them_in_its_order() -> void:
	var screen := _open(_grid())
	var playfield := screen.part("Playfield")
	# No flash for the tool held from the start.
	screen.advance(FRAME)
	assert_bool((playfield.get_node("Flash") as CanvasItem).visible).is_false()
	(
		assert_array(_children(playfield))
		. is_equal(
			[
				"Background",
				"Buttons",
				"Flash",
				"Buried",
				"Tiles",
				"Cracks",
				"Spark",
				"IronSpark",
				"Tool",
				"Cursor",
			]
		)
	)
	assert_array(_children(screen)).is_equal(["Playfield", "Curtain", "Pointer"])
	assert_object(_sprite(screen, "Background").texture).is_same(screen.picture("background"))
	var buttons := playfield.get_node("Buttons").get_children()
	(
		assert_array(buttons.map(func(button: TextureRect) -> Vector2: return button.position))
		. is_equal([Vector2(273, 76), Vector2(273, 156)])
	)
	# The tool in hand lit: its sheet's second half.
	assert_that(_cut(buttons[0])).is_equal(Vector2(34, 0))
	assert_that(_cut(buttons[1])).is_equal(Vector2(0, 0))
	assert_that((buttons[1] as TextureRect).texture.get_size()).is_equal(Vector2(34, 50))
	var tiles := playfield.get_node("Tiles").get_children()
	assert_int(tiles.size()).is_equal(208)
	assert_that((tiles[0] as TextureRect).position).is_equal(Vector2(0, 32))
	assert_that((tiles[207] as TextureRect).position).is_equal(Vector2(240, 224))
	# A cell of 2 layers shows the tiles' third cut.
	assert_that(_cut(tiles[0])).is_equal(Vector2(32, 0))
	assert_that(_sprite(screen, "Cursor").position).is_equal(Vector2(127, 127))
	assert_object((screen.part("Curtain") as TextureRect).texture).is_same(
		screen.picture("black_background")
	)
	# The dynamite unlocked: the other background, three buttons.
	_world.services.mining.dynamite_unlocked = true
	screen = _open(_grid())
	assert_object(_sprite(screen, "Background").texture).is_same(screen.picture("background2"))
	(
		assert_array(
			screen.part("Playfield/Buttons").get_children().map(
				func(button: TextureRect) -> Vector2: return button.position
			)
		)
		. is_equal([Vector2(273, 52), Vector2(273, 116), Vector2(273, 180)])
	)


func test_the_tiles_show_each_cell_s_layers_left_after_a_blow() -> void:
	var grid := _grid(6)
	var screen := await _playing(grid)
	_world.press("ui_accept")
	var tiles := screen.part("Playfield/Tiles")
	# (8, 6) loses 2, the cells beside it 1.
	assert_that(_cut(tiles.get_child(6 * 16 + 8))).is_equal(Vector2(64, 0))
	assert_that(_cut(tiles.get_child(6 * 16 + 9))).is_equal(Vector2(80, 0))
	assert_that(_cut(tiles.get_child(5 * 16 + 8))).is_equal(Vector2(80, 0))
	assert_that(_cut(tiles.get_child(5 * 16 + 9))).is_equal(Vector2(96, 0))


func test_the_cracks_count_the_give_spent_a_row_a_point() -> void:
	var grid := _grid()
	var screen := _open(grid)
	var cracks := screen.part("Playfield/Cracks").get_children()
	(
		assert_array(
			cracks.slice(0, 3).map(func(crack: TextureRect) -> Vector2: return crack.position)
		)
		. is_equal([Vector2(206, 0), Vector2(182, 2), Vector2(158, 2)])
	)
	assert_that((cracks[9] as TextureRect).position).is_equal(Vector2(-10, 2))
	var shown := func() -> Array:
		var rows := []
		for crack: TextureRect in cracks:
			rows.append(int(_cut(crack).y) if crack.visible else -1)
		return rows
	assert_array(shown.call()).is_equal([-1, -1, -1, -1, -1, -1, -1, -1, -1, -1])
	for points: Array in [
		[1, [0, -1, -1, -1, -1, -1, -1, -1, -1, -1]],
		[9, [8 * 28, -1, -1, -1, -1, -1, -1, -1, -1, -1]],
		[10, [8 * 28, 0, -1, -1, -1, -1, -1, -1, -1, -1]],
		[16, [8 * 28, 6 * 25, 0, -1, -1, -1, -1, -1, -1, -1]],
		[23, [8 * 28, 6 * 25, 6 * 25, 25, -1, -1, -1, -1, -1, -1]],
		[61, [8 * 28, 150, 150, 150, 150, 150, 150, 150, 150, 3 * 25]],
	]:
		grid.points = points[0]
		screen._show_wall()
		assert_array(shown.call()).is_equal(points[1])
	assert_that((cracks[0] as TextureRect).size).is_equal(Vector2(50, 28))
	assert_that((cracks[1] as TextureRect).size).is_equal(Vector2(41, 25))


func test_items_and_irons_lie_under_the_tiles_turned_as_they_lie() -> void:
	for turns in 4:
		var grid := _grid()
		var amber := _piece(&"old_amber", ["xx", "x-", "x-"], Vector2i(3, 4), true, turns)
		grid.items.append(amber)
		var screen := _open(grid)
		var buried := screen.part("Playfield/Buried").get_children()
		assert_int(buried.size()).is_equal(4)
		var shown := buried[2] as Sprite2D
		assert_object(shown.texture).is_same(screen.picture("items/old_amber"))
		# Each cell of the picture lands on one of the piece's as it lies.
		for row in 3:
			for column in 2:
				var middle := Vector2(column, row) * 16 + Vector2(8, 8)
				var landed := shown.transform * (middle + shown.offset)
				var cell := Vector2i(((landed - Vector2(0, 32)) / 16).floor())
				var unturned := column == 0 or row == 0
				(
					assert_bool(amber.covers(cell))
					. override_failure_message(
						"turned %d, (%d, %d) on %s" % [turns, column, row, cell]
					)
					. is_equal(unturned)
				)
	var screen := _open(_grid())
	var iron := screen.part("Playfield/Buried").get_child(2) as Sprite2D
	assert_object(iron.texture).is_same(screen.picture("irons/square"))
	assert_that(iron.position).is_equal(Vector2(192, 192))


func test_a_tool_taken_lights_its_button_and_flashes_around_it() -> void:
	var screen := await _playing(_grid())
	var flash := _sprite(screen, "Flash")
	_world.press("ui_focus_next")
	var buttons := screen.part("Playfield/Buttons").get_children()
	assert_that(_cut(buttons[0])).is_equal(Vector2(0, 0))
	assert_that(_cut(buttons[1])).is_equal(Vector2(34, 0))
	assert_bool(flash.visible).is_false()
	var seen := []
	for frame in 9:
		screen.advance(FRAME)
		seen.append(_cut(flash) if flash.visible else null)
	# The mace's row; the reference shows its columns 0, 1, 1.
	(
		assert_array(seen)
		. is_equal(
			[
				Vector2(0, 64),
				Vector2(0, 64),
				Vector2(46, 64),
				Vector2(46, 64),
				Vector2(46, 64),
				Vector2(46, 64),
				Vector2(46, 64),
				null,
				null,
			]
		)
	)
	assert_that(flash.position).is_equal(Vector2(267, 148))
	assert_that(flash.size).is_equal(Vector2(46, 64))
	# A tool taken during a flash: the flash goes on for the new one.
	_world.press("ui_focus_next")
	_frames(screen, 2)
	_world.press("ui_focus_next")
	_frames(screen, 4)
	assert_that(_cut(flash)).is_equal(Vector2(46, 64))
	_frames(screen, 2)
	assert_bool(flash.visible).is_true()
	assert_that(_cut(flash)).is_equal(Vector2(46, 64))
	_frames(screen, 2)
	assert_bool(flash.visible).is_false()


## The times, in milliseconds, at which `seen` changes over `seconds`
## of `screen`.
static func _changes(screen: WgMiningScreen, seen: Callable, seconds: float) -> Array:
	var times := []
	var last: Variant = seen.call()
	for step in roundi(seconds / STEP):
		screen.advance(STEP)
		var now: Variant = seen.call()
		if now != last:
			times.append(roundi((step + 1) * STEP * 1000))
			last = now
	return times


func test_each_step_comes_at_the_reference_s_second_not_at_the_frame() -> void:
	_world.services.mining.dynamite_unlocked = true
	var screen := await _playing(_grid(6))
	var tool := _sprite(screen, "Tool")
	var spark := _sprite(screen, "Spark")
	var flash := _sprite(screen, "Flash")
	var tool_seen := func() -> Array: return [tool.visible, tool.position, _cut(tool)]
	var spark_seen := func() -> Array: return [spark.visible, _cut(spark)]
	screen.cursor = Vector2i(5, 5)
	_world.press("ui_accept")
	var plain_times := _changes(screen, spark_seen, 0.3)
	screen.advance(1.0)
	_world.press("ui_accept")
	var swing_times := _changes(screen, tool_seen, 0.6)
	_world.press("ui_focus_next")
	var flash_times := _changes(screen, func() -> Array: return [flash.visible, _cut(flash)], 0.2)
	_world.press("ui_focus_next")
	screen.advance(1.0)
	_world.press("ui_accept")
	var throw_times := _changes(screen, tool_seen, 0.6)
	screen.cursor = Vector2i(8, 6)
	_world.press("ui_accept")
	var item_times := _changes(screen, spark_seen, 0.3)
	assert_array(plain_times).is_equal([10, 40, 100, 160, 190, 220])
	assert_array(swing_times).is_equal([10, 40, 170, 240, 350, 450])
	assert_array(flash_times).is_equal([10, 50, 130])
	assert_array(throw_times).is_equal([10, 100, 170, 280, 390, 490])
	assert_array(item_times).is_equal([10, 40, 100, 120, 160, 190, 220])


func test_a_pickaxe_swings_over_the_cell_its_spark_on_an_item() -> void:
	var screen := await _playing(_grid())
	var tool := _sprite(screen, "Tool")
	var spark := _sprite(screen, "Spark")
	_world.press("ui_accept")
	assert_bool(tool.visible).is_true()
	assert_that(tool.position).is_equal(Vector2(142, 108))
	assert_object(tool.texture.get_size()).is_equal(Vector2(25, 29))
	assert_that(spark.position).is_equal(Vector2(111, 111))
	var swing := []
	var sparks := []
	for frame in 27:
		screen.advance(FRAME)
		swing.append([tool.position, int(_cut(tool).x)] if tool.visible else null)
		sparks.append(int(_cut(spark).x) / 50 if spark.visible else -1)
	var raised := [Vector2(142, 108), 0]
	var low := [Vector2(134, 116), 0]
	var struck := [Vector2(142, 108), 25]
	var back := [Vector2(145, 108), 25]
	assert_array(swing).is_equal(
		(
			[raised, raised]
			+ [low, low, low, low, low, low, low, low]
			+ [struck, struck, struck, struck]
			+ [back, back, back, back, back, back]
			+ [struck, struck, struck, struck, struck, struck]
			+ [null]
		)
	)
	assert_array(sparks.slice(0, 15)).is_equal([1, 1, 2, 2, 2, 3, 3, 4, 4, -1, -1, 4, 4, -1, -1])
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.PLAYING)
	# The next blow shows the tool struck until its first step.
	screen.cursor = Vector2i(0, 0)
	_world.press("ui_accept")
	assert_that(_cut(tool).x).is_equal(25.0)
	assert_that(tool.position).is_equal(Vector2(14, 12))
	screen.advance(FRAME)
	assert_that(_cut(tool).x).is_equal(0.0)


func test_the_dynamite_is_thrown_its_steps_its_time() -> void:
	_world.services.mining.dynamite_unlocked = true
	var screen := await _playing(_grid())
	_world.press("ui_focus_next")
	_world.press("ui_focus_next")
	var tool := _sprite(screen, "Tool")
	_world.press("ui_accept")
	assert_object(tool.texture.get_size()).is_equal(Vector2(27, 32))
	var steps := []
	for frame in 30:
		screen.advance(FRAME)
		steps.append([tool.position, int(_cut(tool).x)] if tool.visible else null)
	var held := [Vector2(142, 108), 0]
	var thrown := [Vector2(127, 123), 27]
	var further := [Vector2(124, 123), 27]
	var back := [Vector2(130, 123), 27]
	assert_array(steps).is_equal(
		(
			[held, held, held, held, held]
			+ [thrown, thrown, thrown, thrown, thrown]
			+ [further, further, further, further, further, further]
			+ [back, back, back, back, back, back, back]
			+ [thrown, thrown, thrown, thrown, thrown, thrown]
			+ [null]
		)
	)
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.PLAYING)


func test_a_spark_blinks_on_nothing_an_iron_sparks_its_own_when_bare() -> void:
	var grid := _grid(6)
	var screen := await _playing(grid)
	var spark := _sprite(screen, "Spark")
	var iron_spark := _sprite(screen, "IronSpark")
	var blinks := func() -> Array:
		var seen := []
		for frame in 15:
			screen.advance(FRAME)
			seen.append(
				(int(_cut(spark).x) / 50 if spark.visible else -1) if not iron_spark.visible else 9
			)
		screen.advance(1.0)
		return seen
	# Nothing under the cell: the first cut, blinking.
	screen.cursor = Vector2i(5, 5)
	_world.press("ui_accept")
	assert_array(blinks.call()).is_equal([0, 0, -1, -1, -1, 0, 0, 0, 0, -1, -1, 0, 0, -1, -1])
	# The item's spark, left on its last cut.
	grid.layers.fill(2)
	screen.cursor = Vector2i(8, 6)
	_world.press("ui_accept")
	blinks.call()
	# An iron under earth: the spark as it was left, the reference's.
	grid.layers.fill(6)
	screen.cursor = Vector2i(12, 10)
	_world.press("ui_accept")
	assert_array(blinks.call()).is_equal([4, 4, -1, -1, -1, 4, 4, 4, 4, -1, -1, 4, 4, -1, -1])
	# A bare iron: the iron's spark, where the tool's would be.
	grid.layers.fill(2)
	_world.press("ui_accept")
	assert_that(iron_spark.position).is_equal(Vector2(175, 175))
	assert_array(blinks.call()).is_equal([9, 9, -1, -1, -1, 9, 9, 9, 9, -1, -1, 9, 9, -1, -1])


func test_a_curtain_falls_and_rises_as_the_game_opens() -> void:
	var grid := _grid()
	var screen := _open(grid)
	var curtain := screen.part("Curtain") as TextureRect
	var playfield := screen.part("Playfield") as Control
	assert_bool(curtain.visible).is_true()
	assert_bool(playfield.visible).is_false()
	assert_float(curtain.position.y).is_equal(-240.0)
	screen.advance(0.25)
	assert_float(curtain.position.y).is_equal(-120.0)
	_frames(screen, 15)
	assert_float(curtain.position.y).is_equal(0.0)
	assert_bool(playfield.visible).is_true()
	screen.advance(0.25)
	assert_float(curtain.position.y).is_equal(-120.0)
	screen.advance(0.25)
	assert_bool(curtain.visible).is_false()
	assert_bool(_world.dialogue.is_open()).is_false()
	screen.advance(1.0)
	_world.write()
	assert_str(_world.box_text()).is_equal("Something pinged in the wall! 2 confirmed!")
	_world.press("ui_accept")
	await get_tree().process_frame
	# One long wait: the curtain up all the same.
	screen = _open(_grid())
	curtain = screen.part("Curtain") as TextureRect
	screen.advance(2.0)
	assert_bool(curtain.visible).is_false()
	assert_bool((screen.part("Playfield") as Control).visible).is_true()


func test_the_curtain_falls_with_the_wall_in_half_a_second_and_stays() -> void:
	var grid := _grid()
	grid.points = 60
	var screen := await _playing(grid)
	var curtain := screen.part("Curtain") as TextureRect
	_world.press("ui_accept")
	screen.advance(0.45)
	screen.advance(0.0)
	assert_bool(curtain.visible).is_true()
	assert_float(curtain.position.y).is_equal(-240.0)
	screen.advance(0.25)
	assert_float(curtain.position.y).is_equal(-120.0)
	screen.advance(0.25)
	assert_float(curtain.position.y).is_equal(0.0)
	_world.write()
	assert_str(_world.box_text()).is_equal("The wall has collapsed!")
	assert_bool(curtain.visible).is_true()


func test_without_the_look_s_cursor_the_engine_s_frame_moves_with_the_arrows() -> void:
	var screen := await _playing(_grid())
	var cursor := screen.part("Playfield/Cursor") as TextureRect
	assert_object(cursor.texture).is_null()
	assert_that(cursor.size).is_equal(Vector2(18, 18))
	_world.press("ui_left")
	_world.press("ui_up")
	assert_that(cursor.position).is_equal(Vector2(111, 111))


func test_the_look_s_keyboard_cursor_stands_a_pixel_out_of_the_cell() -> void:
	_save("keyboard_cursor", 20, 20)
	var screen := await _playing(_grid())
	var cursor := screen.part("Playfield/Cursor") as TextureRect
	assert_object(cursor.texture).is_same(screen.picture("keyboard_cursor"))
	assert_that(cursor.size).is_equal(Vector2(20, 20))
	assert_that(cursor.position).is_equal(Vector2(127, 127))


func test_the_pointer_finds_each_tool_s_button_on_its_picture_the_wall_on_the_tiles() -> void:
	_world.services.mining.dynamite_unlocked = true
	var screen := await _playing(_grid())
	var parts := screen.get_node("Pointer")
	assert_that((parts.get_node("Wall") as Control).get_rect()).is_equal(Rect2(0, 32, 256, 208))
	var buttons := []
	for index in 3:
		buttons.append((parts.get_node("Tool%d" % index) as Control).get_rect())
	(
		assert_array(buttons)
		. is_equal(
			[
				Rect2(273, 52, 34, 50),
				Rect2(273, 116, 34, 50),
				Rect2(273, 180, 34, 50),
			]
		)
	)
	# Hovered, a cell takes the look's cursor, a pixel out of it.
	Mouse.move_onto(parts.get_node("Wall") as Control, Vector2(2 * 16 + 4, 3 * 16 + 4))
	assert_that(_sprite(screen, "Cursor").position).is_equal(Vector2(31, 79))
	Mouse.press_on(parts.get_node("Tool2") as Control)
	assert_str(screen.tool).is_equal("dynamite")
	assert_that(_cut(screen.part("Playfield/Buttons").get_child(2))).is_equal(Vector2(34, 0))
