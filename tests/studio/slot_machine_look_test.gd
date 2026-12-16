extends GdUnitTestSuite

# Studio's slot machine: the engine's slot machine drawn as the reference
# draws its casino's; pictures made by the test, their sizes Studio's.

const World := preload("res://tests/support/bag_screen_world.gd")
const MapConfigs := preload("res://addons/wildgrass/studio/studio_map_configs.gd")
const TICK := 1.0 / 60.0

var _world: World
var _folder := ""
var _pictures: Dictionary[String, Texture2D] = {}


func before_test() -> void:
	_world = World.new(self)
	_folder = _world.sandbox.root + "graphics/interface/"
	var sizes := {
		"casino/base": Vector2i(320, 214),
		"tcard/button_background": Vector2i(320, 26),
		"pokedex/buttons": Vector2i(149, 39),
		"pokedex/key_short": Vector2i(160, 80),
	}
	for digit in 10:
		sizes["casino/n%d" % digit] = Vector2i(6, 10)
	for symbol in range(1, 8):
		sizes["casino/v%d" % symbol] = Vector2i(28, 22)
	for picture_name: String in sizes:
		var path := _folder + picture_name + ".png"
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var size: Vector2i = sizes[picture_name]
		Image.create(size.x, size.y, false, Image.FORMAT_RGBA8).save_png(path)
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json("config/look.json", {"interface_folder": _folder})
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	for picture_name: String in sizes:
		_pictures[picture_name] = WgStudioSlotMachineScreen._Look.picture(
			look, _folder, picture_name
		)
	_world.screens.set_scene(
		&"slot_machine", "res://addons/wildgrass/studio/look/studio_slot_machine_screen.tscn"
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _open(coins := 100) -> WgStudioSlotMachineScreen:
	_world.story.set_value(&"coins", coins)
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var screen := (
		_world.screens.open(&"slot_machine", {"random": random}) as WgStudioSlotMachineScreen
	)
	screen.set_process(false)
	return screen


static func _frames(screen: WgSlotMachineScreen, count: int) -> void:
	for each in count:
		screen.advance(TICK)


func _shown(screen: WgStudioSlotMachineScreen, path: String) -> Texture2D:
	return (screen.part(path) as TextureRect).texture


## The digits number `number_name` shows, its leftmost first.
func _number(screen: WgStudioSlotMachineScreen, number_name: String) -> String:
	var written := ""
	var holder := screen.part(number_name)
	for digit in range(holder.get_child_count() - 1, -1, -1):
		var shown := _shown(screen, "%s/%d" % [number_name, digit])
		written += str(
			range(10).filter(func(at: int) -> bool: return shown == _pictures["casino/n%d" % at])[0]
		)
	return written


func _click(
	screen: WgStudioSlotMachineScreen,
	pressed: bool,
	where := Vector2(10, 10),
	button := MOUSE_BUTTON_LEFT
) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = pressed
	click.position = where
	(screen.part("Keys/Key3") as Control).gui_input.emit(click)


func test_the_base_lies_under_the_keys_the_numbers_and_the_reels() -> void:
	var screen := _open()
	var background := screen.part("background") as TextureRect
	assert_object(background.texture).is_same(_pictures["casino/base"])
	assert_object(background.position).is_equal(Vector2.ZERO)
	var order := ["background", "Keys", "coins", "bet", "reels"].map(
		func(path: String) -> int: return screen.part(path).get_index()
	)
	assert_array(order).is_equal([0, 1, 2, 3, 4])
	assert_object(screen.part("Quit")).is_null()
	# The engine's Godot theme draws nothing under the pictures.
	await assert_error(func() -> void: screen._draw()).is_success()


func test_the_quit_button_shows_alone_with_its_word() -> void:
	var screen := _open()
	for at in 3:
		assert_bool((screen.part("Keys/Key%d" % at) as Control).visible).is_false()
	assert_bool((screen.part("Keys/Key3") as Control).visible).is_true()
	assert_str((screen.part("Keys/Key3/Word") as Label).text).is_equal(
		TranslationServer.translate("wg.slot_machine.quit")
	)


func test_the_coins_show_on_seven_digits_the_bet_on_three() -> void:
	var screen := _open(4250)
	assert_object((screen.part("coins") as Control).position).is_equal(Vector2(114, 188))
	assert_object((screen.part("bet") as Control).position).is_equal(Vector2(174, 188))
	assert_str(_number(screen, "coins")).is_equal("0004250")
	assert_str(_number(screen, "bet")).is_equal("001")
	assert_object((screen.part("coins/0") as Control).position).is_equal(Vector2(36, 0))
	assert_object((screen.part("coins/6") as Control).position).is_equal(Vector2.ZERO)
	_world.press("ui_up")
	_world.press("ui_accept")
	assert_str(_number(screen, "coins")).is_equal("0004250")
	_frames(screen, 1)
	assert_str(_number(screen, "coins")).is_equal("0004248")
	assert_str(_number(screen, "bet")).is_equal("002")
	for reel in 3:
		screen.reels[reel] = PackedInt32Array([2, 2, 2, 2, 2, 2, 2])
		screen.turns[reel] = 0
	_world.press("ui_left")
	_world.press("ui_up")
	_world.press("ui_right")
	_frames(screen, 1)
	assert_str(_number(screen, "bet")).is_equal("297")
	assert_str(_number(screen, "coins")).is_equal("0004251")


func test_each_reel_shows_its_symbols_a_little_see_through_turning_round() -> void:
	var screen := _open()
	for reel in 3:
		var seen := screen.part("reels/%d" % reel) as Control
		assert_object(seen.position).is_equal(Vector2(104 + 40 * reel, 64))
		assert_object(seen.size).is_equal(Vector2(28, 66))
		assert_bool(seen.clip_contents).is_true()
		assert_float(seen.modulate.a).is_equal_approx(224.0 / 255.0, 0.0001)
		for at in 10:
			var symbol := screen.reels[reel][at % 7]
			assert_object(_shown(screen, "reels/%d/band/%d" % [reel, at])).is_same(
				_pictures["casino/v%d" % (symbol + 1)]
			)
			(
				assert_float((screen.part("reels/%d/band/%d" % [reel, at]) as Control).position.y)
				. is_equal(22.0 * at)
			)
	_world.press("ui_accept")
	_frames(screen, 3)
	var band := screen.part("reels/0/band") as Control
	assert_float(band.position.y).is_equal(-148.0)
	assert_int(screen.turns[0]).is_equal(148)


func test_the_quit_button_clicked_shows_pressed_released_on_it_leaves_while_betting() -> void:
	var screen := _open()
	var cut := _shown(screen, "Keys/Key3") as AtlasTexture
	_world.press("ui_accept")
	_click(screen, true)
	assert_float(cut.region.position.y).is_equal(0.0)
	_click(screen, false)
	assert_bool(screen.is_closed()).is_false()
	screen.stage = WgSlotMachineScreen.Stage.BETTING
	_click(screen, true)
	assert_float(cut.region.position.y).is_equal(20.0)
	_click(screen, false, Vector2(-5, 10))
	assert_float(cut.region.position.y).is_equal(0.0)
	assert_bool(screen.is_closed()).is_false()
	_click(screen, true, Vector2(10, 10), MOUSE_BUTTON_RIGHT)
	_click(screen, false, Vector2(10, 10), MOUSE_BUTTON_RIGHT)
	assert_bool(screen.is_closed()).is_false()
	assert_int((screen.part("Keys/Key3") as Control).mouse_filter).is_equal(
		Control.MOUSE_FILTER_STOP
	)
	_click(screen, true)
	_click(screen, false)
	assert_bool(screen.is_closed()).is_true()


func test_its_casino_pictures_are_imported_with_the_look() -> void:
	var casino := WgStudioSlotMachineScreen.PICTURES.filter(
		func(picture_name: String) -> bool: return picture_name.begins_with("casino/")
	)
	assert_int(casino.size()).is_equal(18)
	for picture_name: String in casino:
		assert_str(MapConfigs.INTERFACE_PICTURES.find_key(picture_name)).is_equal(
			"interface/" + picture_name
		)
