## Builds Studio's look (feature 27) from a `look` config: its fonts, as
## Studio draws them, and its windowskins, cut in nine by a builder.
extends RefCounted

const _ShadowShader := preload("res://addons/wildgrass/studio/look/studio_shadow.gdshader")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")
## How far italics lean, for each pixel up: a row of letters moves aside by
## whole pixels, its font drawn without antialiasing.
const LEAN := 0.25
## Seconds the reference takes from one screen to another: its transition
## of 16 ticks, the screen it leaves held still and mixed into the new one.
const CROSSFADE := 16.0 / 60.0
## Where the copies of a text stand for Studio's shadow, beside Godot's own
## (1, 1).
const SHADOW_COPIES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]


## The builder of `skin`: `message_box` for a skin named `m_…`, else
## `generic`; `[x, y, width, height, left, top, right, bottom]`.
static func builder_of(skin: String, builders: Dictionary) -> Array:
	var found: Array = builders.get(
		"message_box" if skin.to_lower().begins_with("m_") else "generic", [16, 16, 8, 8, 16, 8]
	)
	var made := found.duplicate()
	if made.size() == 6:
		made.append_array([made[4], made[5]])
	return made


## `texture` cut by `builder` as Studio draws a window: the corners as they
## are, the edges and the middle tiled (the last tile cut), the contents
## inside the builder's margins.
static func skin_box(texture: Texture2D, builder: Array) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture
	var x: int = builder[0]
	var y: int = builder[1]
	var width: int = builder[2]
	var height: int = builder[3]
	box.texture_margin_left = x
	box.texture_margin_top = y
	box.texture_margin_right = texture.get_width() - x - width
	box.texture_margin_bottom = texture.get_height() - y - height
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.content_margin_left = builder[4]
	box.content_margin_top = builder[5]
	box.content_margin_right = builder[6]
	box.content_margin_bottom = builder[7]
	return box


## Studio's font `id` as Studio draws it: its size in game pixels, no
## antialiasing, scaled to the window by whole steps; null if none. Read
## once for the look, then kept.
static func font(look: WgStudioLookConfig, id: String) -> FontFile:
	return font_at(look, id, font_size(look, id))


## Font `id`'s file at `size`, as `font()`: the reference writes a text in
## a font's file at another's size (a message in font 5 at font 0's).
static func font_at(look: WgStudioLookConfig, id: String, size: int) -> FontFile:
	var given: Dictionary = look.fonts.get(id, {})
	if given.is_empty():
		return null
	var path := look.fonts_folder.path_join(str(given.get("file", "")))
	var key := "font %s %d" % [path, size]
	if not look.built.has(key):
		look.built[key] = _read_font(path, size)
	return look.built[key]


static func _read_font(path: String, size: int) -> FontFile:
	if not FileAccess.file_exists(path):
		return null
	var made := FontFile.new()
	if made.load_dynamic_font(path) != OK:
		return null
	made.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	made.hinting = TextServer.HINTING_NONE
	made.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	made.fixed_size = size
	made.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	return made


## `used` leaning to the right, for italics: the same letters, as wide.
static func leaning(used: Font) -> FontVariation:
	var made := FontVariation.new()
	made.base_font = used
	made.variation_transform = Transform2D(Vector2(1.0, LEAN), Vector2(0.0, 1.0), Vector2.ZERO)
	return made


## The size and line height of font `id`.
static func font_size(look: WgStudioLookConfig, id: String) -> int:
	return int((look.fonts.get(id, {}) as Dictionary).get("size", 13))


static func line_height(look: WgStudioLookConfig, id: String) -> int:
	return int((look.fonts.get(id, {}) as Dictionary).get("line", 16))


## The gap Godot leaves between a text's lines for one every `height`, its
## font's lines `ascent` + `descent` high: the reference writes each line a
## line height below the last, whatever its font's own height.
static func line_gap(height: int, ascent: float, descent: float) -> int:
	return height - roundi(ascent + descent)


## A window in the skin `skin_name`, cut by its builder (`wider`, a choices'
## or a speaker's: 10 pixels more for an `m_` skin), for a skin no frame of
## the look names: a script's (`m_21`). Built once for the look; null without the skin.
static func window(look: WgStudioLookConfig, skin_name: String, wider := false) -> StyleBox:
	var key := "window %s %s" % [skin_name, wider]
	if not look.built.has(key):
		var texture := skin(look, skin_name)
		var made: StyleBoxTexture = null
		if texture != null:
			made = skin_box(texture, builder_of(skin_name, look.builders))
			if wider and skin_name.to_lower().begins_with("m_"):
				made.content_margin_right += 10
		look.built[key] = made
	return look.built[key]


## A windowskin of the look; null if missing.
static func skin(look: WgStudioLookConfig, skin_name: String) -> Texture2D:
	return picture(look, look.skins_folder, skin_name)


## The skin of a window in the message frame picked, `style`, or the look's
## first while none is: a frame with a message kit gives the skin its kit
## names for the windows the kit does not draw.
static func window_skin(look: WgStudioLookConfig, style: String) -> String:
	var picked := style if not style.is_empty() else first_skin(look)
	var kit: Variant = look.message_kits.get(picked)
	return str((kit as Dictionary).get("windows", "message")) if kit is Dictionary else picked


## The skin of the look's first frame, its default; `message` without any.
static func first_skin(look: WgStudioLookConfig) -> String:
	var first: Variant = look.frames[0] if not look.frames.is_empty() else {}
	return str((first as Dictionary).get("skin", "message")) if first is Dictionary else "message"


## The `look` config of a config registry, declared there if it was not;
## the look's defaults without a registry.
static func config_of(registry: WgConfigService) -> WgStudioLookConfig:
	if registry == null:
		return WgStudioLookConfig.new()
	if not registry.is_registered(&"look"):
		registry.register(&"look", WgStudioLookConfig, "look")
	var found := registry.get_config(&"look") as WgStudioLookConfig
	return found if found != null else WgStudioLookConfig.new()


## Picture `picture_name` (`.png`) of `folder`: imported, or read from the
## file in a Studio project; null if missing. Read once for the look, then
## kept, missing or not.
static func picture(look: WgStudioLookConfig, folder: String, picture_name: String) -> Texture2D:
	var path := folder.path_join(picture_name + ".png")
	var key := "picture " + path
	if not look.built.has(key):
		look.built[key] = read_picture(path)
	return look.built[key]


## Picture `picture_name` of `folder` as an image, to read its pixels (the
## colours' palette); read once for the look, then kept; null if missing.
static func image(look: WgStudioLookConfig, folder: String, picture_name: String) -> Image:
	var key := "image " + folder.path_join(picture_name)
	if not look.built.has(key):
		var texture := picture(look, folder, picture_name)
		look.built[key] = texture.get_image() if texture != null else null
	return look.built[key]


## The picture in `path`: an imported resource, else read from its file;
## null if none.
static func read_picture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var image := Image.load_from_file(path) if FileAccess.file_exists(path) else null
	return ImageTexture.create_from_image(image) if image != null else null


## A label written as Studio writes a text: its shadow one pixel right, one
## down and one both. Its theme is `text_theme`'s.
static func shadowed_label(text: String, look: WgStudioLookConfig) -> Label:
	var label := Label.new()
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_shadow(label, look)
	return label


## Gives a label or a rich text Studio's shadow: Godot's own takes the
## diagonal, never grown; two copies behind it, in the shadow's color, the
## right and the bottom. `follow_shadow()` keeps them on its text.
static func add_shadow(text: Control, look: WgStudioLookConfig) -> void:
	# Godot grows a shadow by a pixel all round unless told not to.
	text.add_theme_constant_override(&"shadow_outline_size", 0)
	var colored := ShaderMaterial.new()
	colored.shader = _ShadowShader
	colored.set_shader_parameter(&"shadow", look.shadow_color)
	for offset: Vector2i in SHADOW_COPIES:
		var copy := text.duplicate(0) as Control
		copy.name = "Shadow%d%d" % [offset.x, offset.y]
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# The text's whole rect, a pixel aside, whatever its size later.
		copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		copy.offset_left += offset.x
		copy.offset_right += offset.x
		copy.offset_top += offset.y
		copy.offset_bottom += offset.y
		copy.show_behind_parent = true
		# Seen through the text's own fade, never a fade of its own: a box
		# fading in gives its text a modulate that a copy made then keeps.
		copy.modulate = Color.WHITE
		copy.self_modulate = Color.WHITE
		copy.material = colored
		copy.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
		text.add_child(copy)
	follow_shadow(text)


## The copies of `text`'s shadow on its text now: the same words, letters
## shown and scroll. A label made centred (`centred_in`, its box's left and
## width) is centred again by its ink, as the reference centres a text: half
## the room left, rounded down.
static func follow_shadow(text: Control) -> void:
	if text is Label and text.has_meta(&"centred_in"):
		var written := text as Label
		var box: Vector2 = written.get_meta(&"centred_in")
		# Without its font, no width, as `width_of()` of `studio_text.gd`.
		var used := (
			written.get_theme_font(&"font") if written.has_theme_font_override(&"font") else null
		)
		var ink := _Text.ink_width(used, written.get_theme_font_size(&"font_size"), written.text)
		written.position.x = _Text.centred_x(box.x, int(box.y), ink)
	for offset: Vector2i in SHADOW_COPIES:
		var copy := text.get_node_or_null(NodePath("Shadow%d%d" % [offset.x, offset.y])) as Control
		if copy == null:
			continue
		if text is Label:
			(copy as Label).text = (text as Label).text
			(copy as Label).visible_characters = (text as Label).visible_characters
		elif text is RichTextLabel:
			var rich := text as RichTextLabel
			var rich_copy := copy as RichTextLabel
			rich_copy.theme_type_variation = rich.theme_type_variation
			rich_copy.horizontal_alignment = rich.horizontal_alignment
			if rich_copy.text != rich.text:
				rich_copy.text = rich.text
			rich_copy.visible_characters = rich.visible_characters
			rich_copy.get_v_scroll_bar().value = rich.get_v_scroll_bar().value


## Studio's text: font 0 in color 0 and its shadow's color, Godot's shadow
## one pixel right and down, never grown, for labels and rich texts. Built
## once for the look, then shared: not to be changed.
static func text_theme(look: WgStudioLookConfig) -> Theme:
	var key := (
		"text_theme "
		+ var_to_str([look.fonts_folder, look.fonts, look.text_color, look.shadow_color])
	)
	if not look.built.has(key):
		look.built[key] = _new_text_theme(look)
	return look.built[key]


static func _new_text_theme(look: WgStudioLookConfig) -> Theme:
	var theme := Theme.new()
	var text_font := font(look, "0")
	if text_font != null:
		theme.default_font = text_font
		for kind: StringName in [&"italics_font", &"bold_italics_font"]:
			theme.set_font(kind, &"RichTextLabel", leaning(text_font))
	var size := font_size(look, "0")
	theme.default_font_size = size
	var separation := maxi(line_height(look, "0") - size, 0)
	# The message's lines a line height apart, as Godot draws font 0's.
	var message_separation := (
		line_gap(line_height(look, "0"), text_font.get_ascent(size), text_font.get_descent(size))
		if text_font != null
		else separation
	)
	for type: StringName in [&"RichTextLabel", &"Label"]:
		theme.set_color(
			&"default_color" if type == &"RichTextLabel" else &"font_color", type, look.text_color
		)
		theme.set_color(&"font_shadow_color", type, look.shadow_color)
		theme.set_constant(&"shadow_offset_x", type, 1)
		theme.set_constant(&"shadow_offset_y", type, 1)
		theme.set_constant(&"shadow_outline_size", type, 0)
	theme.set_constant(&"line_separation", &"RichTextLabel", message_separation)
	theme.set_constant(&"line_spacing", &"Label", separation)
	return theme


## A text variation `MessageText_<id>` for each font: its file at font 0's
## size (the theme's own size), the lines as far apart as font 0's (the reference's message
## window writes in a font's file at its text's size, `apply_font`).
static func _add_message_fonts(theme: Theme, look: WgStudioLookConfig) -> void:
	var size := font_size(look, "0")
	var line := line_height(look, "0")
	for id: Variant in look.fonts:
		var used := font_at(look, str(id), size)
		if used == null:
			continue
		var type := StringName("MessageText_%s" % id)
		theme.set_type_variation(type, &"RichTextLabel")
		for kind: StringName in [&"normal_font", &"bold_font"]:
			theme.set_font(kind, type, used)
		for kind: StringName in [&"italics_font", &"bold_italics_font"]:
			theme.set_font(kind, type, leaning(used))
		theme.set_constant(
			&"line_separation", type, line_gap(line, used.get_ascent(size), used.get_descent(size))
		)


## The message box's theme: font 0 in Studio's colors and shadow, a frame
## variation `MessageFrame_<skin>` for each frame, `StudioChoices_<skin>`
## for its choices, `MessageSpeaker_<skin>` for a speaker's window in it,
## `StudioName` for the speaker's window of the others. Built once for
## the look, then shared: not to be changed.
static func message_theme(look: WgStudioLookConfig) -> Theme:
	var key := (
		"message_theme "
		+ var_to_str(
			[
				look.fonts_folder,
				look.fonts,
				look.text_color,
				look.shadow_color,
				look.skins_folder,
				look.frames,
				look.builders
			]
		)
	)
	if not look.built.has(key):
		look.built[key] = _new_message_theme(look)
	return look.built[key]


static func _new_message_theme(look: WgStudioLookConfig) -> Theme:
	var theme := _new_text_theme(look)
	for state: StringName in [
		&"font_color",
		&"font_pressed_color",
		&"font_hover_color",
		&"font_focus_color",
		&"font_hover_pressed_color"
	]:
		theme.set_color(state, &"Button", look.text_color)
	theme.set_color(&"font_disabled_color", &"Button", Color("606060"))
	theme.set_color(&"font_outline_color", &"Button", look.shadow_color)
	for state: StringName in [
		&"normal", &"pressed", &"hover", &"focus", &"disabled", &"hover_pressed"
	]:
		theme.set_stylebox(state, &"Button", StyleBoxEmpty.new())
	for frame: Variant in look.frames:
		var skin_name := str((frame as Dictionary).get("skin", "")) if frame is Dictionary else ""
		var texture := skin(look, skin_name)
		if texture == null:
			continue
		var builder := builder_of(skin_name, look.builders)
		for prefix: String in ["MessageFrame_", "StudioChoices_", "MessageSpeaker_"]:
			var type := StringName(prefix + skin_name)
			theme.set_type_variation(type, &"PanelContainer")
			var box := skin_box(texture, builder)
			# A skin of the message box's own, its right edge thick: its
			# choices and speaker's window 10 pixels wider.
			if prefix != "MessageFrame_" and skin_name.to_lower().begins_with("m_"):
				box.content_margin_right += 10
			theme.set_stylebox(&"panel", type, box)
	_add_message_fonts(theme, look)
	var plain := skin(look, "message")
	if plain != null:
		theme.set_type_variation(&"StudioName", &"PanelContainer")
		theme.set_stylebox(
			&"panel", &"StudioName", skin_box(plain, builder_of("message", look.builders))
		)
	return theme
