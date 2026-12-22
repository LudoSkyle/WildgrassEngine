extends GdUnitTestSuite

# The timer drawn as Studio's: its words, colour and place; a palette made
# by the test.

const World := preload("res://tests/support/walking_world.gd")
const StudioTimer := preload("res://addons/wildgrass/studio/look/studio_timer.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	_world.map()
	var skins := _world.sandbox.root + "skins/"
	DirAccess.make_dir_recursive_absolute(skins)
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(skins + "_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json("config/look.json", {"skins_folder": skins})
	_world.screens.set_scene(&"timer", "res://addons/wildgrass/studio/look/studio_timer.tscn")


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_its_time_in_colour_9_centred_in_the_48_pixels_at_the_top_right() -> void:
	_world.events.values.restore_timer({"on": true, "seconds": 95})
	var shown := _world.events.values.display
	assert_object(shown).is_instanceof(StudioTimer)
	var look := (shown as WgStudioTimer).look
	var written := shown.get_node(shown.label) as Label
	assert_str(written.text).is_equal("01:35")
	assert_float(written.get_theme_color(&"font_color").r).is_equal_approx(9 / 32.0, 0.01)
	# With no font here: no ink, its middle at 24; its line 32 high, its
	# words 2 pixels up.
	var size := StudioTimer._Look.font_size(look, "0")
	assert_vector(written.global_position).is_equal(
		Vector2(320 - 48 + 24, StudioTimer._Frame.text_top(0, 32, size, size))
	)
	# Its shadow says the same.
	for copy: Node in written.get_children():
		assert_str((copy as Label).text).is_equal("01:35")
	assert_int(written.get_child_count()).is_greater(0)
	shown.show_seconds(94)
	assert_str((written.get_child(0) as Label).text).is_equal("01:34")
