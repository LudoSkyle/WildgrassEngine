## The place's banner drawn as Studio draws it (feature 30, the reference's
## map panel): the windowskin `panel_<id>`, else `pannel_<id>`, its zone's
## name centred on it 2 pixels up, in colour 10, or the colour a Studio code
## at its start gives (`\c[n]`, left out). It starts at (2, -30), moves down
## 32 pixels in 0.54 s, a pixel at a time, stays 1.5 s and moves back up.
## Point `wildgrass/screens/location_banner` to its scene.
class_name WgStudioLocationBanner
extends WgLocationBanner

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")

## Where it starts, and how far down it moves, as the reference's.
const START := Vector2(2, -30)
const DROP := 32
## The name's colour, unless the name says another.
const COLOR := 10

var look: WgStudioLookConfig

var _frame: _Frame
var _color := RegEx.create_from_string("\\\\c\\[([0-9]+)\\]")


## Reads its backgrounds, at the game's start: every `panel_`/`pannel_`
## windowskin, the theme, the font.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	_Look.font(look_config, "0")
	var folder := look_config.skins_folder
	for file: String in (
		DirAccess.get_files_at(folder)
		if DirAccess.dir_exists_absolute(folder)
		else PackedStringArray()
	):
		if file.ends_with(".png") and (file.begins_with("panel_") or file.begins_with("pannel_")):
			_Look.skin(look_config, file.get_basename())


## Studio's background of `style` (`panel_<id>`): `panel_<id>`, else
## `pannel_<id>`; null if neither.
static func background(look_config: WgStudioLookConfig, style: StringName) -> Texture2D:
	var id := String(style).trim_prefix("panel_")
	var found := _Look.skin(look_config, "panel_" + id)
	return found if found != null else _Look.skin(look_config, "pannel_" + id)


func _ready() -> void:
	super._ready()
	slide_seconds = 0.54
	stay_seconds = 1.5


func show_zone(text: String, banner_style: StringName) -> void:
	_build()
	var found := _color.search(text)
	super.show_zone(_color.sub(text, "", true), banner_style)
	_frame.set_color(
		get_node(label) as Label, found.get_string(1).to_int() if found != null else COLOR
	)


## The background of `banner_style`, the name centred on it.
func _show_style(banner_style: StringName) -> void:
	var back := get_node(String(panel) + "/Background") as TextureRect
	back.texture = background(look, banner_style)
	var size := back.texture.get_size() if back.texture != null else Vector2.ZERO
	back.size = size
	# Its size kept as the banner fits the panel to what it holds.
	(get_node(panel) as Control).custom_minimum_size = size
	var written := get_node(label) as Label
	var used := _Look.font(look, "0")
	var font_size := _Look.font_size(look, "0")
	var ascent := roundi(used.get_ascent(font_size)) if used != null else font_size
	written.position.y = _Frame.text_top(0, int(size.y), font_size, ascent)
	written.size.x = size.x
	written.set_meta(&"centred_in", Vector2(0, size.x))
	_Look.follow_shadow(written)


func rest_bottom() -> float:
	var box := _panel()
	return START.y + DROP + box.size.y if box != null else 0.0


## The panel `amount` of the way down, a pixel at a time.
func _place(amount: float) -> void:
	var box := _panel()
	if box != null:
		box.position = Vector2(START.x, int(START.y + DROP * amount))


## Its nodes, once: the background, the name in Studio's font and shadow.
func _build() -> void:
	if _frame != null:
		return
	if look == null:
		look = _Look.config_of(config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, null)
	var box := get_node(panel) as Control
	var back := TextureRect.new()
	back.name = "Background"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(back)
	var written := _frame.label(box, Vector2.ZERO, 0, HORIZONTAL_ALIGNMENT_CENTER, COLOR)
	written.name = "Name"
