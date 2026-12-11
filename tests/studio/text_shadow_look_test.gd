extends GdUnitTestSuite

# Studio's look (feature 27): a text's shadow, its two copies right and
# down and Godot's own on the diagonal.

const World := preload("res://tests/support/walking_world.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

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


func _look() -> WgStudioLookConfig:
	var look := WgStudioLookConfig.new()
	look.skins_folder = _skins
	look.fonts_folder = _world.sandbox.root + "Fonts/"
	look.frames = [{"skin": "message", "name": "X/Y"}, {"skin": "m_1", "name": "Gold"}]
	return look


func test_a_text_s_shadow_is_drawn_right_down_and_both_as_studio_s_never_grown() -> void:
	var look := _look()
	# Under Studio's theme, whose shadow the copies must not draw again.
	var holder := Control.new()
	holder.theme = Look.text_theme(look)
	add_child(holder)
	var label := Look.shadowed_label("Bag", look)
	holder.add_child(label)
	assert_int(label.get_theme_constant(&"shadow_outline_size")).is_equal(0)
	var copies: Array = []
	for copy: Label in label.get_children():
		copies.append(
			[
				copy.text,
				copy.position,
				copy.show_behind_parent,
				(copy.material as ShaderMaterial).get_shader_parameter(&"shadow"),
				copy.get_theme_color(&"font_shadow_color").a
			]
		)
	assert_array(copies).is_equal(
		[
			["Bag", Vector2(1, 0), true, look.shadow_color, 0.0],
			["Bag", Vector2(0, 1), true, look.shadow_color, 0.0]
		]
	)
	# Sized as the text, whatever its size later.
	label.size = Vector2(60, 40)
	assert_that((label.get_child(0) as Control).get_rect()).is_equal(Rect2(1, 0, 60, 40))
	label.text = "Sac"
	Look.follow_shadow(label)
	assert_str((label.get_child(1) as Label).text).is_equal("Sac")
	holder.free()
	# Godot's own shadow never grown, in the theme too.
	var theme := Look.text_theme(look)
	for type: StringName in [&"Label", &"RichTextLabel"]:
		assert_bool(theme.has_constant(&"shadow_outline_size", type)).is_true()
		assert_int(theme.get_constant(&"shadow_outline_size", type)).is_equal(0)
		# Its diagonal: Godot's own shadow, one pixel right and down, Studio's colour.
		(
			assert_array(
				[
					theme.get_constant(&"shadow_offset_x", type),
					theme.get_constant(&"shadow_offset_y", type),
					theme.get_color(&"font_shadow_color", type)
				]
			)
			. is_equal([1, 1, look.shadow_color])
		)


func test_a_rich_text_s_shadow_follows_its_words_its_letters_shown_and_its_scroll() -> void:
	var rich := RichTextLabel.new()
	rich.bbcode_enabled = true
	rich.size = Vector2(80, 16)
	rich.text = "[color=red]One[/color] two three four five six"
	add_child(rich)
	# Shadowed while fading in: the copies seen through the text's fade.
	rich.modulate.a = 0.0
	rich.self_modulate.a = 0.5
	Look.add_shadow(rich, _look())
	for copy: CanvasItem in [rich.get_node("Shadow10"), rich.get_node("Shadow01")]:
		assert_array([copy.modulate, copy.self_modulate]).is_equal([Color.WHITE, Color.WHITE])
	rich.modulate.a = 1.0
	rich.text = "Hello there, again and again and again."
	rich.visible_characters = 5
	rich.get_v_scroll_bar().max_value = 100
	rich.get_v_scroll_bar().page = 16
	rich.get_v_scroll_bar().value = 16
	Look.follow_shadow(rich)
	var copy := rich.get_node("Shadow01") as RichTextLabel
	copy.get_v_scroll_bar().max_value = 100
	copy.get_v_scroll_bar().page = 16
	Look.follow_shadow(rich)
	(
		assert_array(
			[copy.text, copy.visible_characters, copy.get_v_scroll_bar().value, copy.bbcode_enabled]
		)
		. is_equal([rich.text, 5, 16.0, true])
	)
	rich.free()
