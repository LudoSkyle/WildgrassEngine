extends GdUnitTestSuite

# Studio's Pokédex screens (feature 27): the engine's list and entry drawn as
# the reference draws them; pictures made by the test, their sizes Studio's,
# and a bitmap font whose letters' advances and ink the test knows.

const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const World := preload("res://tests/support/walking_world.gd")
const _Parts := preload("res://addons/wildgrass/studio/look/studio_pokedex_parts.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _world: World
var _folder := ""
var _words := Translation.new()
var _front := ImageTexture.create_from_image(Image.create(80, 60, false, Image.FORMAT_RGBA8))
var _icon := ImageTexture.create_from_image(Image.create(64, 32, false, Image.FORMAT_RGBA8))


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	_folder = _world.sandbox.root + "graphics/interface/"
	for picture: Array in [
		["team/fond", 336, 256],
		["tcard/button_background", 320, 26],
		["pokedex/buttons", 149, 39],
		["pokedex/key_short", 160, 80],
		["pokedex/arrow", 16, 14],
		["pokedex/but_list", 141, 36],
		["pokedex/but_listshadow", 141, 36],
		["pokedex/but_scroll", 8, 8],
		["pokedex/catch", 16, 16],
		["pokedex/frame", 320, 28],
		["pokedex/frameinfos", 320, 217],
		["pokedex/scroll", 6, 169],
		["pokedex/wininfos", 186, 113],
		["pokedex/winnum", 85, 56],
		["pokedex/winsprite", 122, 139],
		["pokedex/types", 48, 304],
	]:
		_picture(picture[0], Image.create(picture[1], picture[2], false, Image.FORMAT_RGBA8))
	DirAccess.make_dir_recursive_absolute(_world.sandbox.root + "skins")
	var palette := Image.create(32, 3, false, Image.FORMAT_RGBA8)
	for id in 32:
		palette.set_pixel(id, 1, Color(id / 32.0, 0, 0))
		palette.set_pixel(id, 2, Color(0, 0, id / 32.0))
	palette.save_png(_world.sandbox.root + "skins/_colors.png")
	_world.config.register(&"look", WgStudioLookConfig, "look")
	_world.sandbox.write_json(
		"config/look.json",
		{
			"interface_folder": _folder,
			"skins_folder": _world.sandbox.root + "skins/",
			"type_rows": {"grass": 5, "ground": 9}
		}
	)
	_world.sandbox.write_json("config/pokedex.json", {"seen_only": true})
	# Letters the test measures: each 6 wide, its ink 5 from its start; a
	# space 3.
	var look := _world.config.get_config(&"look") as WgStudioLookConfig
	var path := look.fonts_folder.path_join(str(look.fonts["0"]["file"]))
	look.built["font %s 13" % path] = _bitmap_font()
	_world.screens.set_scene(
		&"pokedex", "res://addons/wildgrass/studio/look/studio_pokedex_screen.tscn"
	)
	_world.screens.set_scene(
		&"pokedex_entry", "res://addons/wildgrass/studio/look/studio_pokedex_entry_screen.tscn"
	)
	_words.locale = "en"
	_world.texts.language = "en"
	for index in 8:
		var species := WgSpecies.new()
		species.id = StringName("mon%d" % index)
		species.number = 101 + index
		species.name = "Mon %d" % index
		species.genus = "Genus %d" % index
		species.description = "One two three four five six seven eight nine ten."
		var form := WgSpeciesForm.new()
		form.types.assign([&"grass", &"ground"] if index == 0 else [&"grass"])
		form.weight = 310.0
		form.height = 2.2
		form.front_offset_y = 4
		form.pictures = {&"front": _front, &"icon": _icon}
		species.forms.append(form)
		_world.species.register(species)


func after_test() -> void:
	StudioWords.remove()
	TranslationServer.remove_translation(_words)
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


func _bitmap_font() -> FontFile:
	var font := FontFile.new()
	font.fixed_size = 13
	var size := Vector2i(13, 0)
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	font.set_texture_image(0, size, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		var glyph: Array = [3, 21, 0] if code == 32 else [6, 0, 5]
		font.set_glyph_advance(0, 13, code, Vector2(glyph[0], 0))
		font.set_glyph_offset(0, size, code, Vector2(glyph[1] - 1, -10))
		font.set_glyph_size(0, size, code, Vector2(glyph[2] + 2, 12))
		font.set_glyph_uv_rect(0, size, code, Rect2(0, 0, glyph[2] + 2, 12))
		font.set_glyph_texture_idx(0, size, code, 0)
	return font


func _picture(picture_name: String, image: Image) -> void:
	var path := _folder + "%s.png" % picture_name
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)


func _open() -> WgStudioPokedexScreen:
	return _world.screens.open(&"pokedex") as WgStudioPokedexScreen


func _entry() -> WgStudioPokedexEntryScreen:
	return _world.screens.top() as WgStudioPokedexEntryScreen


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	# Any crossfade over: the key reaches the screen, one it starts ends.
	_world.screens.advance(1.0)
	_world.screens.handle_input(event)
	_world.screens.advance(1.0)


func _node(screen: Node, path: String) -> Control:
	return screen.get_node(path) as Control


func _text(screen: Node, path: String) -> String:
	return (screen.get_node(path) as Label).text


## The key buttons' words, "" for a hidden one, a greyed one's in
## brackets.
func _keys(screen: Node) -> Array:
	return range(4).map(
		func(at: int) -> String:
			var word := _text(screen, "Keys/Key%d/Word" % at)
			if not _node(screen, "Keys/Key%d" % at).visible:
				return ""
			return "(%s)" % word if _greyed(screen, at) else word
	)


## Key button `at` drawn greyed: the pressed row of its picture, its key
## and word faded.
func _greyed(screen: Node, at: int) -> bool:
	var button := _node(screen, "Keys/Key%d" % at) as TextureRect
	var row := (button.texture as AtlasTexture).region.position.y
	var faded := [_node(button, "Key").modulate.a, _node(button, "Word").modulate.a]
	if row == 20.0 and faded == [0.5, 0.5]:
		return true
	assert_array([row, faded]).is_equal([0.0, [1.0, 1.0]])
	return false


## `text` written in the font's figures, back in digits; anything else a
## question mark.
func _digits(text: String) -> String:
	var read := ""
	for letter in text:
		var digit := "│┤╡╢╖╕╣║╗╝".find(letter)
		read += str(digit) if digit >= 0 else "?"
	return read


## The buttons shown, each `[x, y, number (its figures read), name, under
## its shadow]`.
func _cards(screen: Node) -> Array:
	var shown := []
	for card: Control in screen.get_node("List").get_children():
		if card.visible:
			shown.append(
				[
					card.position.x,
					card.position.y,
					_digits(_text(card, "Number")),
					_text(card, "Name") if _node(card, "Name").visible else "",
					_node(card, "Shadow").visible
				]
			)
	return shown


## Four species seen, three caught, as the reference's captures.
func _four() -> void:
	for index in 3:
		_world.pokedex.catch(StringName("mon%d" % index))
	_world.pokedex.see(&"mon5")


func test_the_parts_lie_in_the_reference_s_order() -> void:
	_four()
	var screen := _open()
	var order := screen.get_children().map(func(child: Node) -> String: return child.name)
	assert_array(order).is_equal(
		["Background", "List", "Scroll", "Counts", "Frame", "Face", "Arrow", "Keys"]
	)
	assert_vector(_node(screen, "Counts").position).is_equal(Vector2(0, 152))
	assert_vector(_node(screen, "Face").position).is_equal(Vector2(3, 9))
	assert_vector(_node(screen, "Scroll").position).is_equal(Vector2(309, 36))
	# As the reference: moves without the cursor sound, the whole list kept.
	assert_array([screen.quiet_moves, screen.hide_after_last_seen]).is_equal([true, false])


func test_a_short_list_starts_on_the_second_button_the_others_shaded() -> void:
	_four()
	var screen := _open()
	assert_array(_cards(screen)).is_equal(
		[
			[147.0, 62.0, "101", "Mon 0", false],
			[163.0, 102.0, "102", "Mon 1", true],
			[163.0, 142.0, "103", "Mon 2", true],
			[163.0, 182.0, "106", "Mon 5", true]
		]
	)
	assert_bool((_node(screen, "List").get_child(0) as Control).visible).is_false()
	assert_vector(_node(screen, "Arrow").position).is_equal(Vector2(127, 73))
	var last := _node(screen, "List").get_child(4) as Control
	assert_bool(_node(last, "Catch").visible).is_false()
	assert_bool(_node(_node(screen, "List").get_child(1), "Catch").visible).is_true()
	# The icon's first drawing, its middle at (17, 15).
	var icon := _node(last, "Icon") as TextureRect
	assert_vector(icon.position).is_equal(Vector2(1, -1))
	assert_object((icon.texture as AtlasTexture).region).is_equal(Rect2(0, 0, 32, 32))
	for _step in 3:
		_press("ui_down")
	(
		assert_array(_cards(screen).map(func(card: Array) -> float: return card[0]))
		. is_equal([163.0, 163.0, 163.0, 147.0])
	)
	assert_float(_node(screen, "Arrow").position.y).is_equal(193.0)


func test_a_long_list_keeps_the_cursor_on_the_third_button() -> void:
	for index in 8:
		_world.pokedex.see(StringName("mon%d" % index))
	var screen := _open()
	_press("ui_down")
	(
		assert_array(_cards(screen).map(func(card: Array) -> String: return card[2]))
		. is_equal(["101", "102", "103", "104", "105"])
	)
	_press("ui_down")
	# On the third row, the cursor on the third button.
	assert_array(_cards(screen)[2]).is_equal([147.0, 102.0, "103", "Mon 2", false])
	_press("ui_down")
	var cards := _cards(screen)
	(
		assert_array(cards.map(func(card: Array) -> String: return card[2]))
		. is_equal(["102", "103", "104", "105", "106", "107"])
	)
	assert_array(cards[2]).is_equal([147.0, 102.0, "104", "Mon 3", false])
	# The scroll bar's button: 150 pixels for the whole list.
	assert_float(_node(screen, "Scroll/Button").position.y).is_equal(5.0 + 150 * 3 / 7)
	assert_float(_node(screen, "Scroll/Button").position.x).is_equal(-1.0)


func test_a_list_of_five_is_long_already() -> void:
	for index in 5:
		_world.pokedex.see(StringName("mon%d" % index))
	var screen := _open()
	for _step in 3:
		_press("ui_down")
	(
		assert_array(_cards(screen).map(func(card: Array) -> String: return card[2]))
		. is_equal(["102", "103", "104", "105"])
	)
	assert_float(_cards(screen)[2][0]).is_equal(147.0)


func test_every_species_shows_the_numbers_of_those_not_seen_alone() -> void:
	_world.pokedex.see(&"mon1")
	var screen := _open()
	assert_array(_cards(screen)).is_equal([[147.0, 62.0, "102", "Mon 1", false]])
	assert_bool(_node(screen, "Scroll").visible).is_false()
	_press("ui_focus_prev")
	assert_array(_cards(screen).slice(0, 3)).is_equal(
		[
			[163.0, 62.0, "101", "", true],
			[147.0, 102.0, "102", "Mon 1", false],
			[163.0, 142.0, "103", "", true]
		]
	)
	assert_bool(_node(screen, "Scroll").visible).is_true()


func test_the_counts_follow_their_bold_words() -> void:
	_four()
	var screen := _open()
	assert_str(_text(screen, "Counts/Seen")).is_equal("4")
	assert_str(_text(screen, "Counts/Caught")).is_equal("3")
	# "SEEN:" in bold: 4 letters of 6, the last's ink 5, a pixel a letter
	# more; then 4.
	assert_float(_node(screen, "Counts/Seen").position.x).is_equal(29.0 + 5 + 4)
	assert_float(_node(screen, "Counts/Caught").position.x).is_equal(53.0 + 9 + 4)
	var word := _node(screen, "Counts/SeenWord")
	assert_int(word.get_child_count()).is_equal(11)
	assert_str((word.get_child(10) as Label).text).is_equal("SEEN:")


func test_the_face_shows_the_species_under_the_cursor() -> void:
	_four()
	var screen := _open()
	var front := _node(screen, "Face/Front") as TextureRect
	assert_object(front.texture).is_same(_front)
	# Its bottom middle at (60, 124), raised by its offset.
	assert_vector(front.position).is_equal(Vector2(20, 60))
	assert_str((_node(screen, "Face/Name").get_child(0) as Label).text).is_equal("MON 0")
	_world.pokedex.forget(&"mon0")
	_world.pokedex.forget(&"mon1")
	_world.pokedex.forget(&"mon2")
	_world.pokedex.forget(&"mon5")
	screen.refresh()
	assert_bool(front.visible).is_false()
	assert_str((_node(screen, "Face/Name").get_child(0) as Label).text).is_empty()


func test_the_keys_hide_what_does_nothing() -> void:
	_world.pokedex.see(&"mon1")
	var screen := _open()
	assert_array(_keys(screen)).is_equal([": infos", "", ": alt. list", ": cancel"])
	_press("ui_focus_prev")
	_press("ui_up")
	assert_array(_keys(screen)).is_equal(["(: infos)", "", ": alt. list", ": cancel"])
	screen.close()
	_world.pokedex.config().actions["list"] = ""
	_world.pokedex.forget(&"mon1")
	screen = _open()
	assert_array(_keys(screen)).is_equal(["(: infos)", "", "", ": cancel"])
	assert_bool(_node(screen, "Arrow").visible).is_false()


func test_the_arrow_steps_two_pixels_right_and_back_each_half_second() -> void:
	_four()
	var screen := _open()
	var shifts := []
	for _step in 12:
		shifts.append(screen.arrow_shift)
		screen._process(0.0625)
	assert_array(shifts).is_equal([0, 0, 1, 1, 2, 1, 1, 0, 0, 0, 1, 1])
	assert_float(_node(screen, "Arrow").position.x).is_equal(127.0 + 2)


func test_the_entry_of_a_species_caught_its_details_in_the_info_panel() -> void:
	_four()
	_world.species.find(&"mon0").forms[0].description = "The form's own words."
	_open()
	_press("ui_accept")
	var entry := _entry()
	var order := entry.get_children().map(func(child: Node) -> String: return child.name)
	assert_array(order).is_equal(
		["Background", "Frame", "Face", "Info", "Description", "Cry", "Keys"]
	)
	assert_vector(_node(entry, "Info").position).is_equal(Vector2(131, 35))
	assert_str(_text(entry, "Info/Number")).is_equal("No. 101")
	assert_str(_text(entry, "Info/Form")).is_equal("MON 0")
	assert_str(_text(entry, "Info/Genus")).is_equal("Genus 0")
	assert_str(_text(entry, "Info/Weight")).is_equal("Weight: 310.00 kg")
	assert_str(_text(entry, "Info/Height")).is_equal("Height: 2.20 m")
	var cells := [_node(entry, "Info/Type1"), _node(entry, "Info/Type2")].map(
		func(cell: Control) -> Rect2: return ((cell as TextureRect).texture as AtlasTexture).region
	)
	assert_array(cells).is_equal([Rect2(0, 80, 48, 16), Rect2(0, 144, 48, 16)])
	assert_str(_text(entry, "Description")).is_equal("The form's own words.")
	assert_array(_keys(entry)).is_equal([": habitat", "(: forms)", "(: cry)", ": cancel"])
	var places := ["Catch", "Number", "Form", "Genus", "Weight", "Height", "Type1", "Type2"].map(
		func(path: String) -> Vector2: return _node(entry, "Info/" + path).position
	)
	# Each text's box at the reference's place, its letters 2 lower in it.
	assert_array(places + [_node(entry, "Description").position]).is_equal(
		[
			Vector2(8, 4),
			Vector2(29, 6),
			Vector2(29 + 38 + 5, 6),
			Vector2(9, 29),
			Vector2(9, 69),
			Vector2(9, 89),
			Vector2(25, 47),
			Vector2(112, 47),
			Vector2(11, 153)
		]
	)
	# One type: no second cell.
	_press("ui_down")
	assert_object((_node(entry, "Info/Type2") as TextureRect).texture).is_null()


func test_the_entry_breaks_its_description_in_298_pixels() -> void:
	var words := "aa ".repeat(40).strip_edges()
	_world.species.find(&"mon0").description = words
	_four()
	_open()
	_press("ui_accept")
	var written := _text(_entry(), "Description")
	assert_str(written).is_equal(_Text.wrapped(_entry().look, words, 298))
	assert_int(written.count("\n")).is_equal(2)


func test_the_entry_shows_a_female_form_on_both_panels() -> void:
	_four()
	var female := ImageTexture.create_from_image(Image.create(40, 50, false, Image.FORMAT_RGBA8))
	var form := _world.species.find(&"mon0").forms[0]
	form.female_rate = 50.0
	form.pictures[&"front_female"] = female
	_open()
	_press("ui_accept")
	_press("ui_focus_next")
	assert_object((_node(_entry(), "Face/Front") as TextureRect).texture).is_same(female)


func test_the_entry_of_a_species_seen_only_shows_its_face() -> void:
	_four()
	var screen := _open()
	for _step in 3:
		_press("ui_down")
	_press("ui_accept")
	var entry := _entry()
	for path: String in ["Catch", "Weight", "Height", "Type1", "Type2"]:
		assert_bool(_node(entry, "Info/" + path).visible).is_false()
	# Seen: its number, name and genus still.
	for path: String in ["Number", "Form", "Genus"]:
		assert_bool(_node(entry, "Info/" + path).visible).is_true()
	assert_array([_text(entry, "Info/Number"), _text(entry, "Info/Form")]).is_equal(
		["No. 106", "MON 5"]
	)
	assert_str(_text(entry, "Info/Genus")).is_equal("Genus 5")
	assert_str(_text(entry, "Description")).is_empty()
	assert_str((_node(entry, "Face/Name").get_child(0) as Label).text).is_equal("MON 5")
	assert_object(screen).is_not_null()


func test_the_entry_in_french_its_form_name_in_upper_case_its_decimal_comma() -> void:
	_words.locale = "fr"
	_words.add_message("wg.pokedex.weight", "Poids : {weight} kg")
	_words.add_message("wg.decimal_point", ",")
	TranslationServer.add_translation(_words)
	_world.texts.language = "fr"
	_picture("pokedex/types_fr", Image.create(48, 320, false, Image.FORMAT_RGBA8))
	_four()
	_open()
	_press("ui_accept")
	assert_str(_text(_entry(), "Info/Form")).is_equal("MON 0")
	# The language's types' sheet.
	var cell := (_node(_entry(), "Info/Type1") as TextureRect).texture as AtlasTexture
	assert_int(cell.atlas.get_height()).is_equal(320)
	assert_str(_text(_entry(), "Info/Weight")).is_equal("Poids : 310,00 kg")


func test_the_entry_goes_round_silent_cries_at_its_key_and_shows_the_forms_key() -> void:
	_four()
	var mon := _world.species.find(&"mon0")
	var second := mon.forms[0].duplicate() as WgSpeciesForm
	second.form = 1
	second.name = "Mon Zero"
	second.pictures = {&"front": _front, &"icon": _icon}
	mon.forms.append(second)
	_world.pokedex.see(&"mon0", 1)
	var stream := AudioStreamWAV.new()
	mon.forms[0].pictures[&"cry"] = stream
	_open()
	_press("ui_accept")
	var entry := _entry()
	assert_array([entry.cry_on_open, entry.wraps, entry.quiet_moves]).is_equal([false, true, true])
	assert_object((entry.get_node("Cry") as AudioStreamPlayer).stream).is_null()
	assert_array(_keys(entry)).is_equal([": habitat", ": forms", ": cry", ": cancel"])
	_press("ui_focus_next")
	assert_str(_text(entry, "Info/Form")).is_equal("MON ZERO")
	assert_array(_keys(entry)).is_equal([": habitat", ": forms", "(: cry)", ": cancel"])
	_press("ui_up")
	assert_str((_node(entry, "Face/Name").get_child(0) as Label).text).is_equal("MON 5")


func test_the_entry_drifts_on_from_the_list_s_background() -> void:
	_four()
	var screen := _open()
	screen._process(0.3)
	var drifted := _node(screen, "Background").position
	_press("ui_accept")
	assert_vector(_node(_entry(), "Background").position).is_equal(drifted)


func test_an_entry_shown_alone_crossfades_in_16_ticks_its_keys_the_cry_and_quit() -> void:
	_four()
	var entry := (
		_world.screens.open(&"pokedex_entry", {"species": &"mon1"}) as WgStudioPokedexEntryScreen
	)
	assert_float(entry.crossfade * 60.0).is_equal_approx(16.0, 0.001)
	assert_bool(_world.screens.is_crossfading()).is_true()
	assert_str(_text(entry, "Info/Form")).is_equal("MON 1")
	assert_array(_keys(entry)).is_equal(["", "", ": cry", ": cancel"])
	_world.screens.advance(1.0)
	_press("ui_cancel")
	assert_bool(entry.is_closed()).is_true()
	# From the list, a page of it: at once.
	_open()
	_press("ui_accept")
	assert_float(_entry().crossfade).is_equal(0.0)


func test_the_bold_text_is_four_inks_over_seven_shadows_centred_by_its_ink() -> void:
	_four()
	var screen := _open()
	var group := _node(screen, "Face/Name")
	var offsets := group.get_children().map(
		func(copy: Node) -> Vector2: return (copy as Control).position
	)
	assert_array(offsets).is_equal(
		[
			Vector2(1, -1),
			Vector2(2, -1),
			Vector2(1, 0),
			Vector2(2, 0),
			Vector2(0, 1),
			Vector2(1, 1),
			Vector2(2, 1),
			Vector2(0, 0),
			Vector2(1, 0),
			Vector2(0, -1),
			Vector2(1, -1)
		]
	)
	var font := (group.get_child(0) as Label).get_theme_font(&"font") as FontVariation
	assert_int(font.spacing_glyph).is_equal(1)
	var colors := group.get_children().map(
		func(copy: Node) -> Color: return (copy as Label).get_theme_color(&"font_color")
	)
	var palette := Image.load_from_file(_world.sandbox.root + "skins/_colors.png")
	var shadow := palette.get_pixel(10, 2)
	var ink := palette.get_pixel(10, 1)
	assert_array(colors).is_equal(
		[shadow, shadow, shadow, shadow, shadow, shadow, shadow, ink, ink, ink, ink]
	)
	# "MON 0": 3 letters of 6, a space of 3, the last's ink 5, a pixel a
	# letter more: 31, centred in 116 from 3.
	assert_float(group.position.x).is_equal(3.0 + 42)


func test_the_mouse_reaches_the_buttons_through_what_is_drawn_on_them() -> void:
	for index in 8:
		_world.pokedex.see(StringName("mon%d" % index))
	var screen := _open()
	_world.screens.advance(1.0)
	var buttons: Array[Control] = []
	for card: Control in screen.get_node("List").get_children():
		buttons.append(card)
	assert_int(buttons[0].mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	# The list starts on the second button: over the third, the second row.
	Mouse.move_onto(buttons[2])
	_world.screens.advance(1.0)
	assert_int(screen.cursor).is_equal(1)
	# Over the fifth, the fourth row would move the list: nothing.
	Mouse.move_onto(buttons[4])
	assert_int(screen.cursor).is_equal(1)
	# Resting at the list's bottom edge: a row at a time.
	var last := buttons[-1]
	Mouse.move_onto(last, Vector2(4, last.size.y - 1))
	(screen.get_node("PointerEdges") as Edges).advance(Edges.STEP_SECONDS)
	assert_int(screen.cursor).is_equal(2)
	Mouse.move_onto(buttons[2], Vector2(4, 8))
	# The list moved a row: a click on the fourth opens the fourth row's
	# entry.
	Mouse.press_on(buttons[3])
	_world.screens.advance(1.0)
	assert_object(_entry()).is_not_null()
	assert_str(String(_entry().row()["species"])).is_equal("mon3")


## A click on key button `at` of `screen`, any crossfade over first.
func _click_key(screen: Node, at: int) -> void:
	_world.screens.advance(1.0)
	Mouse.press_on(screen.get_node("Keys/Key%d" % at) as Control)


func test_a_click_on_a_key_button_presses_its_key_a_greyed_one_none() -> void:
	_world.pokedex.see(&"mon1")
	var screen := _open()
	_press("ui_focus_prev")
	_press("ui_up")
	assert_array(_keys(screen)).is_equal(["(: infos)", "", ": alt. list", ": cancel"])
	# Greyed: no key, and it stays greyed.
	_click_key(screen, 0)
	assert_object(_world.screens.top()).is_same(screen)
	assert_array(_keys(screen)).is_equal(["(: infos)", "", ": alt. list", ": cancel"])
	_click_key(screen, 3)
	_world.screens.advance(1.0)
	assert_bool(screen.is_closed()).is_true()
