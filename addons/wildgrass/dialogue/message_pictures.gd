## The pictures a message shows (feature 4): its portraits beside the frame,
## its inset inside it and the pictures written in its text, found by name in
## the graphics folder.
extends RefCounted

## Where the label finds the pictures written in a text (`[picture=name]`):
## each one's path, taken over while its message shows.
const HUNG_FOLDER := "res://wildgrass_hung/"

static var _picture_tag: RegEx


## `value` itself, or the file it names in the graphics folder of `paths`
## (`battlers/steven`, `.png` if no extension); null, reported once, if
## there is none.
static func picture(value: Variant, paths: WgPathsService) -> Texture2D:
	if value is Texture2D:
		return value
	var named := str(value) if value is String or value is StringName else ""
	if named.is_empty():
		return null
	var path := paths.resolve(&"graphics", named) if paths != null else named
	if path.get_extension().is_empty():
		path += ".png"
	if ResourceLoader.exists(path, "Texture2D"):
		return load(path) as Texture2D
	if paths != null:
		paths.report_missing(path, "message picture")
	return null


## `message` with each picture written in it, `[picture=name]` or
## `[picture=name,dx,dy]`, as Godot's `[img]` of a `Hung` picture: as wide
## as the picture, it keeps its line's height. `kept` holds them while the
## message shows, the label finding each by its path. A picture not found is
## left out, reported once.
static func hang(message: String, paths: WgPathsService, kept: Array[Texture2D]) -> String:
	kept.clear()
	if not "[picture=" in message:
		return message
	if _picture_tag == null:
		_picture_tag = RegEx.create_from_string(
			"\\[picture=([^\\],]+)(?:,(-?[0-9]+),(-?[0-9]+))?\\]"
		)
	var result := ""
	var from := 0
	for found: RegExMatch in _picture_tag.search_all(message):
		result += message.substr(from, found.get_start() - from)
		from = found.get_end()
		var shown := picture(found.get_string(1).strip_edges(), paths)
		if shown == null:
			continue
		var hung := Hung.new(
			shown, Vector2(found.get_string(2).to_int(), found.get_string(3).to_int())
		)
		hung.take_over_path(HUNG_FOLDER + str(hung.get_instance_id()))
		kept.append(hung)
		result += "[img=top,top]%s[/img]" % hung.resource_path
	return result + message.substr(from)


## Each portrait `asked` in a node of `shown`, the last one's copies made
## after it as needed; the others hidden. A picture not found is left out.
static func show_portraits(
	shown: Array[TextureRect], asked: Array[Dictionary], paths: WgPathsService
) -> void:
	var count := 0
	for each: Dictionary in asked:
		var texture := picture(each.get("picture"), paths)
		if texture == null:
			continue
		if count == shown.size():
			var copy := shown[0].duplicate() as TextureRect
			copy.name = "%s%d" % [shown[0].name, count + 1]
			shown[-1].add_sibling(copy)
			shown.append(copy)
		var showing := shown[count]
		showing.texture = texture
		showing.flip_h = bool(each.get("mirror", false))
		showing.self_modulate.a = clampf(float(each.get("opacity", 255)) / 255.0, 0.0, 1.0)
		if each.has("x"):
			showing.set_meta(&"x", float(each["x"]))
		else:
			showing.remove_meta(&"x")
		showing.show()
		count += 1
	for hidden in range(count, shown.size()):
		shown[hidden].hide()
		shown[hidden].texture = null


## `text` beside `inset`, `gap` apart: its style's left margin widened by
## both, so that its lines are counted at their real width; without one,
## its own style again: `own`, the scene's, or the theme's if null.
static func widen(text: RichTextLabel, inset: Texture2D, gap: float, own: StyleBox) -> void:
	if own != null:
		text.add_theme_stylebox_override(&"normal", own)
	else:
		text.remove_theme_stylebox_override(&"normal")
	if inset == null:
		return
	var plain := text.get_theme_stylebox(&"normal")
	var widened := plain.duplicate() as StyleBox
	widened.content_margin_left = plain.get_margin(SIDE_LEFT) + inset.get_width() + gap
	text.add_theme_stylebox_override(&"normal", widened)


## A picture written in a line of text (`[picture=name]`): as wide as itself
## and one pixel tall, so that its line keeps its height; drawn whole from the
## top of its place, moved by `shift`, over the lines below it if taller.
class Hung:
	extends Texture2D

	## The picture drawn.
	var picture: Texture2D
	## How far it is drawn from its place, the text not moved.
	var shift := Vector2.ZERO

	func _init(shown: Texture2D, moved := Vector2.ZERO) -> void:
		picture = shown
		shift = moved

	func _get_width() -> int:
		return picture.get_width()

	func _get_height() -> int:
		return 1

	func _has_alpha() -> bool:
		return true

	func _draw(to: RID, at: Vector2, modulate: Color, transpose: bool) -> void:
		picture.draw(to, at + shift, modulate, transpose)

	func _draw_rect(to: RID, rect: Rect2, _tile: bool, modulate: Color, transpose: bool) -> void:
		picture.draw(to, rect.position + shift, modulate, transpose)

	func _draw_rect_region(
		to: RID, rect: Rect2, _region: Rect2, modulate: Color, transpose: bool, _clip: bool
	) -> void:
		picture.draw(to, rect.position + shift, modulate, transpose)
