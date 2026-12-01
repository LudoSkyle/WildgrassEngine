## Builds Studio's look (feature 27) from a `look` config: its fonts, as
## Studio draws them, and its windowskins, cut in nine by a builder.
extends RefCounted


## The builder of `skin`: `message_box` for a skin named `m_…`, else
## `generic`; `[x, y, width, height, left, top, right, bottom]`.
static func builder_of(skin: String, builders: Dictionary) -> Array:
	var found: Array = builders.get("message_box" if skin.to_lower().begins_with("m_") else "generic", [16, 16, 8, 8, 16, 8])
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
## antialiasing, scaled to the window by whole steps; null if none.
static func font(look: WgStudioLookConfig, id: String) -> FontFile:
	var given: Dictionary = look.fonts.get(id, {})
	if given.is_empty():
		return null
	var path := look.fonts_folder.path_join(str(given.get("file", "")))
	if not FileAccess.file_exists(path):
		return null
	var made := FontFile.new()
	if made.load_dynamic_font(path) != OK:
		return null
	made.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	made.hinting = TextServer.HINTING_NONE
	made.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	made.fixed_size = int(given.get("size", 13))
	made.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	return made


## The size and line height of font `id`.
static func font_size(look: WgStudioLookConfig, id: String) -> int:
	return int((look.fonts.get(id, {}) as Dictionary).get("size", 13))


static func line_height(look: WgStudioLookConfig, id: String) -> int:
	return int((look.fonts.get(id, {}) as Dictionary).get("line", 16))


## A windowskin of the look, loaded the first time; null if missing.
static func skin(look: WgStudioLookConfig, skin_name: String) -> Texture2D:
	return picture(look.skins_folder, skin_name)


## Picture `picture_name` (`.png`) of `folder`: imported, or read from the
## file in a Studio project; null if missing.
static func picture(folder: String, picture_name: String) -> Texture2D:
	var path := folder.path_join(picture_name + ".png")
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var image := Image.load_from_file(path) if FileAccess.file_exists(path) else null
	return ImageTexture.create_from_image(image) if image != null else null


## A label written as Studio writes a text: its shadow one pixel right, one
## down and one both (Godot's own shadow takes the diagonal; two copies in
## the shadow's color, behind it, the others). Its theme is `text_theme`'s.
static func shadowed_label(text: String, look: WgStudioLookConfig) -> Label:
	var label := Label.new()
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Godot grows a shadow by a pixel all round unless told not to.
	label.add_theme_constant_override(&"shadow_outline_size", 0)
	for offset: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
		var copy := Label.new()
		copy.name = "Shadow%d%d" % [offset.x, offset.y]
		copy.text = text
		copy.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.position = offset
		copy.show_behind_parent = true
		copy.add_theme_color_override(&"font_color", look.shadow_color)
		copy.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
		label.add_child(copy)
	return label


## Studio's text: font 0 in color 0 and its shadow, one pixel right and
## down, for labels and rich texts.
static func text_theme(look: WgStudioLookConfig) -> Theme:
	var theme := Theme.new()
	var text_font := font(look, "0")
	if text_font != null:
		theme.default_font = text_font
	theme.default_font_size = font_size(look, "0")
	var separation := maxi(line_height(look, "0") - font_size(look, "0"), 0)
	for type: StringName in [&"RichTextLabel", &"Label"]:
		theme.set_color(&"default_color" if type == &"RichTextLabel" else &"font_color", type, look.text_color)
		theme.set_color(&"font_shadow_color", type, look.shadow_color)
		theme.set_constant(&"shadow_offset_x", type, 1)
		theme.set_constant(&"shadow_offset_y", type, 1)
		theme.set_constant(&"line_separation" if type == &"RichTextLabel" else &"line_spacing", type, separation)
	return theme


## The message box's theme: font 0 in Studio's colors and shadow, a frame
## variation `MessageFrame_<skin>` for each frame, `StudioChoices_<skin>`
## for its choices, `StudioName` for the speaker's window.
static func message_theme(look: WgStudioLookConfig) -> Theme:
	var theme := text_theme(look)
	for state: StringName in [&"font_color", &"font_pressed_color", &"font_hover_color", &"font_focus_color", &"font_hover_pressed_color"]:
		theme.set_color(state, &"Button", look.text_color)
	theme.set_color(&"font_disabled_color", &"Button", Color("606060"))
	theme.set_color(&"font_outline_color", &"Button", look.shadow_color)
	for state: StringName in [&"normal", &"pressed", &"hover", &"focus", &"disabled", &"hover_pressed"]:
		theme.set_stylebox(state, &"Button", StyleBoxEmpty.new())
	for frame: Variant in look.frames:
		var skin_name := str((frame as Dictionary).get("skin", "")) if frame is Dictionary else ""
		var texture := skin(look, skin_name)
		if texture == null:
			continue
		var builder := builder_of(skin_name, look.builders)
		for prefix: String in ["MessageFrame_", "StudioChoices_"]:
			var type := StringName(prefix + skin_name)
			theme.set_type_variation(type, &"PanelContainer")
			var box := skin_box(texture, builder)
			# A skin of the message box's own: its choices 10 pixels wider.
			if prefix == "StudioChoices_" and skin_name.to_lower().begins_with("m_"):
				box.content_margin_right += 10
			theme.set_stylebox(&"panel", type, box)
	var plain := skin(look, "message")
	if plain != null:
		theme.set_type_variation(&"StudioName", &"PanelContainer")
		theme.set_stylebox(&"panel", &"StudioName", skin_box(plain, builder_of("message", look.builders)))
	return theme
