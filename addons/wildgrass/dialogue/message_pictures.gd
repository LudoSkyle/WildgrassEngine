## The pictures a message shows (feature 4): its portraits beside the frame
## and its inset inside it, found by name in the graphics folder.
extends RefCounted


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
