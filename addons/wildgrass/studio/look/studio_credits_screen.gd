## Studio's credits (feature 11): the engine's credits drawn as the
## reference draws them, every number read from its code. Each text is
## Studio's: a title in font 20, outlined a pixel in its colour's outline
## and without shadow (colour 11, a scrolled `##` title 12, `###` 13); a
## name or a line in font 0, colour 10, with its shadow. A text is centred
## by its ink on the middle of the screen; a line's two columns end 10
## left of it and start 10 right of it. The splash turns about the middle
## of its picture as the reference's origin, rounded down. What it shows
## and when stays the engine's. Point `wildgrass/screens/credits` to its
## scene.
class_name WgStudioCreditsScreen
extends WgCreditsScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Frame := preload("res://addons/wildgrass/studio/look/studio_frame.gd")
const _Text := preload("res://addons/wildgrass/studio/look/studio_text.gd")

## The fonts and colours of each kind of text: a line or a name, then the
## three titles.
const FONTS: Array[String] = ["0", "20", "20", "20"]
const COLORS: Array[int] = [10, 11, 12, 13]
## A title's outline, a pixel each side (Godot's size counts both).
const OUTLINE := 2

var look: WgStudioLookConfig

var _frame: _Frame
var _colors: Image


## Builds Studio's look as the game starts (foundation: Screens): its two
## fonts; the credits' first opening then reads none of them.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for id: String in FONTS:
		_Look.font(look_config, id)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	theme = _Look.text_theme(look)
	_frame = _Frame.new(look, services.texts)
	_colors = _Look.image(look, look.skins_folder, "_colors")
	super._on_open(args)


func draw_at(seconds: float) -> void:
	super.draw_at(seconds)
	var image := get_node_or_null(splash) as TextureRect
	if image != null and image.texture != null:
		# The reference's origin: the picture's middle, rounded down, on the
		# screen's.
		var middle := (image.size / 2.0).floor()
		image.pivot_offset = middle
		image.position = (view_size() / 2.0).floor() - middle


## Studio's text of `kind` saying `text`, its box's top at `top`: centred by
## its ink on `x` (`align` centre), ending at `x` (right) or starting there
## (left).
func studio_text(
	kind: Kind, text: String, x: float, top: float, align: HorizontalAlignment
) -> Label:
	var made := _frame.label(
		self, Vector2(x, top), 0, align, COLORS[kind], FONTS[kind], false, settings.line_height
	)
	remove_child(made)
	made.text = text
	if kind != Kind.LINE:
		_Frame.unshadow(made)
		made.add_theme_constant_override(&"outline_size", OUTLINE)
		made.add_theme_color_override(&"font_outline_color", outline_color(COLORS[kind]))
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		made.position.x = x - _Text.width_of(look, text, FONTS[kind])
	_Look.follow_shadow(made)
	return made


## Studio's colour `id`'s outline, from the windowskins' `_colors.png` (row
## 0); the look's shadow colour without it.
func outline_color(id: int) -> Color:
	if _colors == null or id >= _colors.get_width():
		return look.shadow_color
	return _colors.get_pixel(id, 0)


func _add_name(group: Control, kind: Kind, text: String, top: float) -> void:
	group.add_child(
		studio_text(
			kind, _label(text), floorf(view_size().x / 2.0), top, HORIZONTAL_ALIGNMENT_CENTER
		)
	)


func _add_line(
	holder: Control, text: String, place: Rect2, align: HorizontalAlignment, kind := Kind.LINE
) -> void:
	var middle := floorf(view_size().x / 2.0)
	var x := middle
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		x = middle - column_gap
	elif align == HORIZONTAL_ALIGNMENT_LEFT:
		x = middle + column_gap
	holder.add_child(studio_text(kind, text, x, place.position.y, align))
