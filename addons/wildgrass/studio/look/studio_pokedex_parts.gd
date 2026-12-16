## What Studio's two Pokédex screens share (feature 27), drawn as the
## reference draws them: the face panel (the species' front picture and its
## name, once seen) and the bold text some of their words are written in.
extends RefCounted

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## The pictures both screens draw, read as the game starts.
const PICTURES: Array[String] = [
	"team/fond",
	"tcard/button_background",
	"pokedex/buttons",
	"pokedex/key_short",
	"pokedex/frame",
	"pokedex/frameinfos",
	"pokedex/winsprite",
	"pokedex/winnum",
	"pokedex/wininfos",
	"pokedex/but_list",
	"pokedex/but_listshadow",
	"pokedex/catch",
	"pokedex/arrow",
	"pokedex/scroll",
	"pokedex/but_scroll",
]
## The face panel's corner; in it, the front picture's bottom middle and the
## name's box, as the reference.
const FACE_AT := Vector2(3, 9)
const FACE_FOOT := Vector2(60, 124)
const NAME_BOX := Rect2(3, 6, 116, 19)
## Studio's color of the Pokédex's words.
const WORDS_COLOR := 10
## A bold letter as the reference draws it: its ink again a pixel right, a
## pixel up and both, each letter a pixel wider; its shadow right of and
## under all that ink.
const BOLD_INK: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, -1)]
const BOLD_SHADOW: Array[Vector2i] = [
	Vector2i(1, -1),
	Vector2i(2, -1),
	Vector2i(1, 0),
	Vector2i(2, 0),
	Vector2i(0, 1),
	Vector2i(1, 1),
	Vector2i(2, 1),
]


## Builds the pictures and fonts both screens draw, as the game starts.
static func prepare(services: WgServices) -> void:
	var look := _Look.config_of(services.config)
	_Look.text_theme(look)
	for id: String in ["0", "20"]:
		_Look.font(look, id)
	bold_font(look)
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for picture: String in PICTURES:
		_Frame.find_picture(look, picture, language)
	types_sheet(look, language)
	_Look.image(look, look.skins_folder, "_colors")


## Font `font_id` (0 unless said) at `size` (its own unless said) as the
## reference makes it bold: each letter a pixel wider; made once for the
## look.
static func bold_font(look: WgStudioLookConfig, font_id := "0", size := 0) -> Font:
	var key := "pokedex bold font " + look.fonts_folder
	if font_id != "0" or size > 0:
		key += " %s %d" % [font_id, size]
	if not look.built.has(key):
		var plain := _Look.font_at(
			look, font_id, size if size > 0 else _Look.font_size(look, font_id)
		)
		var made: FontVariation = null
		if plain != null:
			made = FontVariation.new()
			made.base_font = plain
			made.spacing_glyph = 1
		look.built[key] = made
	return look.built[key]


## The Pokédex's types' sheet (a row of 16 pixels a type) as the reference
## finds it: `pokedex/types_<language>`, else `pokedex/types`.
static func types_sheet(look: WgStudioLookConfig, language: String) -> Texture2D:
	var found := _Look.picture(look, look.interface_folder, "pokedex/types_" + language)
	return found if found != null else _Look.picture(look, look.interface_folder, "pokedex/types")


## How wide the reference makes `text` in bold: from its first letter's ink
## to its last's, each letter a pixel wider, the last one's ink too; in font
## `font_id` at `size` (its own unless said).
static func bold_width(look: WgStudioLookConfig, text: String, font_id := "0", size := 0) -> int:
	var used := size if size > 0 else _Look.font_size(look, font_id)
	return _Text.ink_width(_Look.font_at(look, font_id, used), used, text) + text.length()


## The face panel on `parent`: `pokedex/winsprite`, the picture, the name
## in bold.
static func add_face(frame: _Frame, parent: Control) -> Control:
	var face := frame.sprite(parent, "pokedex/winsprite", FACE_AT)
	face.name = "Face"
	var front := frame.sprite(face, "", FACE_FOOT)
	front.name = "Front"
	var shown_name := add_bold(frame, face, NAME_BOX.position, int(NAME_BOX.size.x), 19, true)
	shown_name.name = "Name"
	return face


## Shows species `found` on the face panel of `look`, its form `form`
## (`female`: its female picture), or nothing if null.
static func show_face(
	face: Control,
	found: WgSpecies,
	form: WgSpeciesForm,
	female: bool,
	texts: WgTextsService,
	look: WgStudioLookConfig
) -> void:
	var front := face.get_node(^"Front") as TextureRect
	front.texture = form.picture(&"front", false, female) if form != null else null
	front.visible = front.texture != null
	if front.texture != null:
		var drawn := front.texture.get_size()
		front.size = drawn
		front.position = Vector2(
			FACE_FOOT.x - int(drawn.x) / 2, FACE_FOOT.y - drawn.y - form.front_offset_y
		)
	var written := texts.label(found.name).to_upper() if found != null else ""
	set_bold(face.get_node(^"Name") as Control, written, look)


## A bold text in Studio's color `color` (10 unless said), in a box at `at`
## `width` wide and `height` high (`centred` in it, at its end if `right`,
## else at its start), as the reference writes it: each copy a `Label`, the
## shadow's first, then the ink's; in font `font_id` at `size` (its own
## unless said).
static func add_bold(
	frame: _Frame,
	parent: Control,
	at: Vector2,
	width: int,
	height: int,
	centred := false,
	right := false,
	color := WORDS_COLOR,
	font_id := "0",
	size := 0
) -> Control:
	var look := frame.look
	var group := Control.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.set_meta(&"box", Rect2(at, Vector2(width, height)))
	group.set_meta(&"centred", centred)
	group.set_meta(&"right", right)
	group.set_meta(&"font", font_id)
	parent.add_child(group)
	if size <= 0:
		size = _Look.font_size(look, font_id)
	var font := bold_font(look, font_id, size)
	group.set_meta(&"size", size)
	var plain := _Look.font_at(look, font_id, size)
	var ascent := roundi(plain.get_ascent(size)) if plain != null else size
	group.position = Vector2(at.x, _Frame.text_top(at.y, height, size, ascent))
	var pair := frame.color_pair(color)
	var offsets: Array[Vector2i] = BOLD_SHADOW + BOLD_INK
	for place in offsets.size():
		var offset: Vector2i = offsets[place]
		var copy := Label.new()
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		copy.position = Vector2(offset)
		if font != null:
			copy.add_theme_font_override(&"font", font)
		copy.add_theme_font_size_override(&"font_size", size)
		copy.add_theme_color_override(
			&"font_color", pair[1] if place < BOLD_SHADOW.size() else pair[0]
		)
		copy.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
		copy.add_theme_constant_override(&"shadow_outline_size", 0)
		group.add_child(copy)
	return group


## Writes `text` in bold text `group` of `look`, placed in its box.
static func set_bold(group: Control, text: String, look: WgStudioLookConfig) -> void:
	var box: Rect2 = group.get_meta(&"box")
	var width := bold_width(
		look, text, str(group.get_meta(&"font", "0")), int(group.get_meta(&"size", 0))
	)
	if group.get_meta(&"centred", false):
		group.position.x = _Text.centred_x(box.position.x, int(box.size.x), width)
	elif group.get_meta(&"right", false):
		group.position.x = box.position.x + box.size.x - width
	for copy: Node in group.get_children():
		(copy as Label).text = text
