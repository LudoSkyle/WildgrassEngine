## A message kit: what a frame's box, name plate, choices, selector, arrow
## and item window are drawn with, when the `look` config gives its skin one
## (`message_kits`); a frame without one is drawn as Studio draws it. Its
## pictures stand beside its skin: `<skin>.png`, then `_name`, `_button`,
## `_item`, `_selector` and `_arrow`.
extends RefCounted

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
## What its pictures are, the frame's without a name.
const PARTS: Array[String] = ["", "name", "button", "item", "selector", "arrow"]
## The states a choice's button is drawn in, all alike.
const BUTTON_STATES: Array[StringName] = [
	&"normal", &"pressed", &"hover", &"focus", &"disabled", &"hover_pressed"
]
## A builder left out: a skin cut in the middle, no room around the text.
const PLAIN_BUILDER: Array = [8, 8, 8, 8, 8, 8, 8, 8]

var skin := ""
## The skin of the windows no kit draws (the menu, the quests' banner).
var windows := "message"
## The frame's gap from the screen's sides, and from its bottom or its top.
var side := 0
var edge := 0
## Between the frame and the name plate or the choices.
var gap := 7
var name_width := 0
var button_size := Vector2(47, 20)
var button_gap := 6
## The choices' gap from the frame's right edge.
var button_inset := 0
## At most this many choices side by side, a column beyond.
var button_row := 3
## How far the selector goes out of the chosen button.
var selector_reach := 4
## The arrow's top left, from the frame's bottom right.
var arrow := Vector2(17, 11)
## The item window's top, the message box in the screen's bottom half.
var item_top := 40
var text_color := Color.WHITE
var text_shadow := Color.TRANSPARENT
var name_color := Color.WHITE
var name_shadow := Color.TRANSPARENT
var button_color := Color.WHITE
var button_shadow := Color.TRANSPARENT
## A message's colour -> the one written instead, to be read on this frame.
var colors: Dictionary[String, String] = {}
## The same for a speaker's name and a choice's words; `colors` without it.
var plate_colors: Dictionary[String, String] = {}

## Its pictures and windows by part. The look keeps its kits: a kit never
## holds the look, or neither would be freed.
var _pictures: Dictionary[String, Texture2D] = {}
var _windows: Dictionary[String, StyleBoxTexture] = {}


## The kit of `skin_name`, read once for the look; null without one.
static func of(look: WgStudioLookConfig, skin_name: String) -> RefCounted:
	if not look.message_kits.get(skin_name) is Dictionary:
		return null
	var key := "kit " + skin_name
	if not look.built.has(key):
		var made := new()
		made._read(look, skin_name, look.message_kits[skin_name])
		look.built[key] = made
	return look.built[key]


## Every kit of the look read, its pictures too, as the game starts.
static func prepare(look: WgStudioLookConfig) -> void:
	for skin_name: Variant in look.message_kits:
		of(look, str(skin_name))


## The kit's window `part` (empty for the frame, `name`, `button`, `item`);
## null without its picture.
func window(part := "") -> StyleBoxTexture:
	return _windows.get(part)


## The kit's picture `part`: a window's, `selector` or `arrow`.
func picture(part := "") -> Texture2D:
	return _pictures.get(part)


## Writes `text` in `color`, its shade one pixel right and down, without
## the copies of Studio's shadow; `restore()` undoes it.
func write(text: Control, color: Color, shade: Color) -> void:
	text.add_theme_color_override(
		&"default_color" if text is RichTextLabel else &"font_color", color
	)
	text.add_theme_color_override(&"font_shadow_color", shade)
	_show_copies(text, false)


## `text` in the theme's colours and Studio's shadow again.
static func restore(text: Control) -> void:
	text.remove_theme_color_override(&"default_color" if text is RichTextLabel else &"font_color")
	text.remove_theme_color_override(&"font_shadow_color")
	_show_copies(text, true)


## `message` with the colours it names replaced by the kit's.
func recolored(message: String) -> String:
	for from: String in colors:
		message = message.replacen("[color=%s]" % from, "[color=%s]" % colors[from])
	return message


## The colour a name or a choice asks, `given`, as the kit writes it.
func plate_color(given: Color) -> Color:
	var replaced: Variant = plate_colors.get("#" + given.to_html(false))
	return Color(str(replaced)) if replaced != null else given


## The choices' model as the kit's button.
func dress_button(button: Button) -> void:
	var box := window("button")
	for state in BUTTON_STATES:
		if box != null:
			button.add_theme_stylebox_override(state, box)
	button.custom_minimum_size = button_size


## The choices' model as its scene has it, `size` its own.
static func undress_button(button: Button, size: Vector2) -> void:
	for state in BUTTON_STATES:
		button.remove_theme_stylebox_override(state)
	button.custom_minimum_size = size


static func _show_copies(text: Control, shown: bool) -> void:
	for offset: Vector2i in _Look.SHADOW_COPIES:
		var copy := text.get_node_or_null("Shadow%d%d" % [offset.x, offset.y]) as Control
		if copy != null:
			copy.visible = shown


func _read(look: WgStudioLookConfig, skin_name: String, given: Dictionary) -> void:
	skin = skin_name
	windows = str(given.get("windows", windows))
	side = int(given.get("side", side))
	edge = int(given.get("edge", edge))
	gap = int(given.get("gap", gap))
	name_width = int(given.get("name_width", name_width))
	button_size = _pair(given.get("button_size"), button_size)
	button_gap = int(given.get("button_gap", button_gap))
	button_inset = int(given.get("button_inset", button_inset))
	button_row = int(given.get("button_row", button_row))
	selector_reach = int(given.get("selector_reach", selector_reach))
	arrow = _pair(given.get("arrow"), arrow)
	item_top = int(given.get("item_top", item_top))
	text_color = _color(given, "text_color", text_color)
	text_shadow = _color(given, "text_shadow", text_shadow)
	name_color = _color(given, "name_color", text_color)
	name_shadow = _color(given, "name_shadow", text_shadow)
	button_color = _color(given, "button_color", text_color)
	button_shadow = _color(given, "button_shadow", text_shadow)
	colors = _replaced(given.get("colors"))
	plate_colors = _replaced(given.get("plate_colors", given.get("colors")))
	for part in PARTS:
		var texture := _Look.skin(look, skin if part.is_empty() else "%s_%s" % [skin, part])
		if texture == null:
			continue
		_pictures[part] = texture
		if part in ["selector", "arrow"]:
			continue
		var builder: Variant = given.get("frame" if part.is_empty() else part)
		var cut: Array = (
			builder if builder is Array and (builder as Array).size() == 8 else PLAIN_BUILDER
		)
		_windows[part] = _Look.skin_box(texture, cut)


static func _replaced(given: Variant) -> Dictionary[String, String]:
	var made: Dictionary[String, String] = {}
	if given is Dictionary:
		for from: Variant in given:
			made[str(from).to_lower()] = str(given[from])
	return made


static func _pair(given: Variant, otherwise: Vector2) -> Vector2:
	if given is Array and (given as Array).size() == 2:
		return Vector2(float(given[0]), float(given[1]))
	return otherwise


static func _color(given: Dictionary, field: String, otherwise: Color) -> Color:
	return Color.from_string(str(given.get(field, "")), otherwise)
