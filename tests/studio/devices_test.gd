extends GdUnitTestSuite

# Studio's graphic and devices settings as the `display` config.

const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioDevices := preload("res://addons/wildgrass/studio/studio_devices.gd")
const StudioData := preload("res://addons/wildgrass/studio/studio_data.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")


func after_test() -> void:
	if _studio != null:
		_studio.uninstall()
	_world.root.free()
	_world.cleanup()


func _write(file: String, data: Dictionary) -> void:
	_world.sandbox.write_json("Data/configs/%s.json" % file, data)


func _display() -> WgDisplayConfig:
	_studio = StudioProject.install(_world)
	return _world.config.get_config(&"display") as WgDisplayConfig


func test_studio_s_vsync_mouse_and_pointer_picture_are_the_display_config_s() -> void:
	_write("graphic_config", {"isSmoothTexture": true, "isVsyncEnabled": false})
	_write("devices_config", {"isMouseDisabled": true, "mouseSkin": "mouse"})
	_world.sandbox.write("graphics/windowskins/mouse.png", "a picture")
	var display := _display()
	assert_array([display.vsync, display.pointer_off, display.pointer]).is_equal(
		[false, true, _world.sandbox.root + "graphics/windowskins/mouse.png"]
	)


func test_a_pointer_picture_studio_does_not_have_leaves_the_system_s() -> void:
	_write("devices_config", {"isMouseDisabled": false, "mouseSkin": "arrow"})
	var display := _display()
	assert_array([display.vsync, display.pointer_off, display.pointer]).is_equal([true, false, ""])
	# Not named only to be refused.
	var said := _world.logged.filter(func(line: String) -> bool: return line.contains("pointer"))
	assert_array(said).is_empty()


func test_no_pointer_named_leaves_the_system_s() -> void:
	_world.sandbox.write("graphics/windowskins/.png", "a picture")
	_world.sandbox.write("graphics/windowskins/3.png", "a picture")
	for skin: Variant in ["", null, 3]:
		var read := func(file: String) -> Dictionary:
			return {"mouseSkin": skin} if file == "devices_config" else {}
		assert_dict(StudioDevices.display_config(read, _world.paths)).is_empty()


func test_the_import_adds_them_to_the_game_s_display_config_the_picture_copied() -> void:
	# The game's graphics apart from Studio's.
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "game/")
	_write("graphic_config", {"isVsyncEnabled": false})
	_write("devices_config", {"isMouseDisabled": false, "mouseSkin": "mouse"})
	_world.sandbox.write("graphics/windowskins/mouse.png", "a picture")
	_world.sandbox.write_json("config/display.json", {"window_scale": 3, "vsync": true})
	var importer := StudioData.new(_world.sandbox.root + "Data")
	var path := _world.sandbox.root + "config/display.json"
	assert_str(importer.write_display_config()).is_equal(path)
	var copy := _world.sandbox.root + "game/windowskins/mouse.png"
	assert_that(JSON.parse_string(FileAccess.get_file_as_string(path))).is_equal(
		{"window_scale": 3.0, "vsync": true, "pointer_off": false, "pointer": copy}
	)
	assert_str(FileAccess.get_file_as_string(copy)).is_equal("a picture")
	# Nothing left to add: nothing written.
	assert_str(importer.write_display_config()).is_empty()
	# None there: none written.
	DirAccess.remove_absolute(path)
	_write("devices_config", {"mouseSkin": "arrow"})
	importer.write_display_config()
	assert_that(JSON.parse_string(FileAccess.get_file_as_string(path))).is_equal({"vsync": false})
	assert_array(importer.problems).is_empty()
