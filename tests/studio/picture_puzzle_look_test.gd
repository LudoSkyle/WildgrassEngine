extends GdUnitTestSuite

# Studio's picture puzzle: the engine's puzzle drawn as the reference draws
# its ruins puzzle, its pictures the look's interface folder's.

const World := preload("res://tests/support/bag_screen_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")
const TICK := 1.0 / 60.0

var _world: World
var _folder: String
var _pictures: Dictionary[String, Texture2D] = {}


func before_test() -> void:
	_world = World.new(self)
	_folder = _world.sandbox.root + "interface/"
	DirAccess.make_dir_recursive_absolute(_folder)
	for row: Array in [
		["puzzle_ruines fond", 24, 24],
		["puzzle_ruines fond2", 96, 119],
		["puzzle_ruines curseur", 24, 24],
		["puzzle_ruines curseur_b", 24, 24],
	]:
		Image.create(row[1], row[2], false, Image.FORMAT_RGBA8).save_png(_folder + row[0] + ".png")
	_world.sandbox.write_json("config/look.json", {"interface_folder": _folder})
	_world.config.register(&"look", WgStudioLookConfig, "look")
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	for name: String in ["fond", "fond2", "curseur", "curseur_b"]:
		_pictures[name] = WgStudioPicturePuzzleScreen._Look.picture(
			look, _folder, "puzzle_ruines " + name
		)
	_world.screens.set_scene(
		&"picture_puzzle", "res://addons/wildgrass/studio/look/studio_picture_puzzle_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _open() -> WgStudioPicturePuzzleScreen:
	var picture := ImageTexture.create_from_image(Image.create(96, 96, false, Image.FORMAT_RGBA8))
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var screen := (
		_world.screens.open(&"picture_puzzle", {"picture": picture, "random": random})
		as WgStudioPicturePuzzleScreen
	)
	screen.set_process(false)
	return screen


static func _frames(screen: WgPicturePuzzleScreen, count: int) -> void:
	for each in count:
		screen.advance(TICK)


func _piece(screen: WgStudioPicturePuzzleScreen, piece: int) -> TextureRect:
	return screen.part("pieces/%d" % piece) as TextureRect


func test_the_background_tiles_the_screen_the_frame_s_picture_under_the_places() -> void:
	var screen := _open()
	var background := screen.part("background") as TextureRect
	assert_object(background.texture).is_same(_pictures["fond"])
	assert_int(background.stretch_mode).is_equal(TextureRect.STRETCH_TILE)
	assert_object(background.position).is_equal(Vector2.ZERO)
	assert_object(background.size).is_equal(Vector2(320, 240))
	var frame := screen.part("frame") as TextureRect
	assert_object(frame.texture).is_same(_pictures["fond2"])
	assert_object(frame.position).is_equal(Vector2(112, 72))
	assert_int(background.get_index()).is_less(frame.get_index())
	assert_int(frame.get_index()).is_less(screen.part("pieces").get_index())
	assert_int(screen.part("pieces").get_index()).is_less(screen.part("cursor").get_index())


func test_each_piece_is_its_square_of_the_picture_on_its_cell() -> void:
	var screen := _open()
	for piece in 16:
		var shown := _piece(screen, piece)
		var square := shown.texture as AtlasTexture
		assert_object(square.atlas).is_same(screen.picture)
		var place := WgPicturePuzzleScreen.place_of(piece) - Vector2i.ONE
		assert_object(square.region).is_equal(Rect2(Vector2(place) * 24, Vector2(24, 24)))
		var cell: Vector2i = screen.cells.find_key(piece)
		assert_object(shown.position).is_equal(Vector2(88, 48) + Vector2(cell) * 24)


func test_the_cursor_shows_its_picture_on_its_cell_see_through_as_it_blinks_off() -> void:
	var screen := _open()
	var cursor := screen.part("cursor") as TextureRect
	assert_object(cursor.texture).is_same(_pictures["curseur"])
	assert_object(cursor.position).is_equal(Vector2(88, 48))
	assert_float(cursor.modulate.a).is_equal(1.0)
	_frames(screen, 20)
	assert_float(cursor.modulate.a).is_equal(0.0)
	_frames(screen, 21)
	assert_float(cursor.modulate.a).is_equal(1.0)
	_world.press("ui_right")
	_frames(screen, 6)
	assert_object(cursor.position).is_equal(Vector2(88, 48))
	_frames(screen, 1)
	assert_object(cursor.position).is_equal(Vector2(112, 48))


func test_a_piece_held_goes_over_the_others_with_the_cursor_its_picture_the_holding_one() -> void:
	var screen := _open()
	var piece: int = screen.cells[Vector2i(0, 0)]
	_world.press("ui_accept")
	_frames(screen, 6)
	var cursor := screen.part("cursor") as TextureRect
	assert_object(cursor.texture).is_same(_pictures["curseur_b"])
	var shown := _piece(screen, piece)
	assert_int(shown.get_index()).is_equal(15)
	_world.press("ui_down")
	_frames(screen, 7)
	assert_object(shown.position).is_equal(Vector2(88, 72))
	assert_object(cursor.position).is_equal(Vector2(88, 72))
	screen.cells.erase(Vector2i(0, 1))
	_world.press("ui_accept")
	_frames(screen, 6)
	assert_object(cursor.texture).is_same(_pictures["curseur"])
	assert_object(shown.position).is_equal(Vector2(88, 72))


func test_the_pictures_are_read_as_the_game_starts() -> void:
	var built := (_world.config.get_config(&"look") as WgStudioLookConfig).built
	built.clear()
	WgStudioPicturePuzzleScreen._prepare(_world.services)
	for name: String in ["fond", "fond2", "curseur", "curseur_b"]:
		assert_bool(built.has("picture " + _folder + "puzzle_ruines %s.png" % name)).is_true()


func test_the_pointer_over_the_pictures_puts_the_cursor_on_the_cell_under_it() -> void:
	var screen := _open()
	_world.screens.advance(1.0)
	var pointer := screen.part("Pointer") as Control
	assert_int(pointer.get_index()).is_equal(screen.get_child_count() - 1)
	Mouse.move_onto(pointer, screen.frame_at + Vector2(3 * 24 + 5, 2 * 24 + 5))
	assert_object(screen.cursor).is_equal(Vector2i(3, 2))
	assert_object((screen.part("cursor") as Control).position).is_equal(
		screen.frame_at + Vector2(72, 48)
	)
