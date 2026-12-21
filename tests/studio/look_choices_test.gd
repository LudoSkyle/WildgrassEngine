extends GdUnitTestSuite

# Studio's look (feature 27): the choices as the reference's window of
# choices writes them, a price apart at the right end.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _skins := ""


func before_test() -> void:
	_world = World.new(self)
	_skins = _world.sandbox.root + "graphics/windowskins/"
	DirAccess.make_dir_recursive_absolute(_skins)
	for pair: Array in [
		["message", 40, 40], ["m_1", 44, 22], ["pause2", 20, 24], ["cursor", 16, 16]
	]:
		Image.create(pair[1], pair[2], false, Image.FORMAT_RGBA8).save_png(
			_skins + pair[0] + ".png"
		)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func test_a_choice_s_price_is_written_at_its_right_end_in_the_text_s_own_colour() -> void:
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json", {"skins_folder": _skins, "fonts_folder": _world.sandbox.root + "Fonts/"}
	)
	_world.screens.set_scene(
		&"message_box", "res://addons/wildgrass/studio/look/studio_message_box.tscn"
	)
	_world.dialogue.ask(
		"Which?", ["50 Coins: 1000$", "[color=#ff0000]Big\u00a0$500[/color]", "Exit 5"]
	)
	await get_tree().process_frame
	var box := _world.dialogue.box as WgStudioMessageBox
	box.advance(10.0)
	for _frame in 2:
		await get_tree().process_frame
	var buttons := box.get_node("Choices/Indent/List").get_children()
	var coins := buttons[0] as Button
	var written := coins.get_child(0) as Label
	var price := coins.get_node("Price") as Label
	assert_array([written.text, price.text, price.horizontal_alignment]).is_equal(
		["50 Coins:", "1000$", HORIZONTAL_ALIGNMENT_RIGHT]
	)
	assert_object(price.get_node_or_null("Shadow10")).is_not_null()
	# The words' shadow is of the words alone, the button's own text drawn
	# neither nor its shadow: no price behind the price.
	assert_str((written.get_node("Shadow10") as Label).text).is_equal("50 Coins:")
	assert_float(coins.get_theme_color(&"font_shadow_color").a).is_equal(0.0)
	assert_float(coins.get_theme_color(&"font_color").a).is_equal(0.0)
	# As wide as its words, its price and two lines' height between.
	var font := written.get_theme_font(&"font")
	var size := written.get_theme_font_size(&"font_size")
	assert_float(coins.custom_minimum_size.x).is_equal(
		(
			font.get_string_size("50 Coins:", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			+ font.get_string_size("1000$", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			+ 2.0 * font.get_height(size)
		)
	)
	# The choice's colour is its words', not its price's.
	var big := buttons[1] as Button
	assert_object((big.get_child(0) as Label).get_theme_color(&"font_color")).is_equal(
		Color("#ff0000")
	)
	assert_bool((big.get_node("Price") as Label).has_theme_color_override(&"font_color")).is_false()
	assert_str((big.get_node("Price") as Label).text).is_equal("$500")
	# No sign, no price.
	assert_object((buttons[2] as Node).get_node_or_null("Price")).is_null()
	assert_str(((buttons[2] as Node).get_child(0) as Label).text).is_equal("Exit 5")
