## The message box dressed by a message's options (feature 4): its speaker's
## window and name, and its text.
extends RefCounted


## The speaker's window shown with a name (`speaker`), in its
## `speaker_style` (`MessageSpeaker_<style>`) or the scene's `variation`,
## the name in its `speaker_color` or the theme's.
static func speaker(
	window: Control, name: Label, options: Dictionary, variation: StringName
) -> void:
	var speaker_text := str(options.get("speaker", ""))
	if window != null:
		window.visible = not speaker_text.is_empty()
		var speaker_style := str(options.get("speaker_style", ""))
		window.theme_type_variation = (
			StringName("MessageSpeaker_" + speaker_style)
			if not speaker_style.is_empty()
			else variation
		)
	if name != null:
		name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name.text = speaker_text
		if options.has("speaker_color"):
			name.add_theme_color_override(&"font_color", options["speaker_color"])
		else:
			name.remove_theme_color_override(&"font_color")


## The text aligned as `align` says (`left`, `center` or `right`), in its
## `font` (`MessageText_<font>`) or the scene's `variation`.
static func text(label: RichTextLabel, options: Dictionary, variation: StringName) -> void:
	if label == null:
		return
	var font := str(options.get("font", ""))
	label.theme_type_variation = (
		StringName("MessageText_" + font) if not font.is_empty() else variation
	)
	label.horizontal_alignment = (
		{"center": HORIZONTAL_ALIGNMENT_CENTER, "right": HORIZONTAL_ALIGNMENT_RIGHT}
		. get(str(options.get("align", "left")), HORIZONTAL_ALIGNMENT_LEFT)
	)


## The player's money beside the box (`nodes`: its window, the `Label` of
## its title and of its amount; `words`: their texts), its words written;
## hidden when not `shown`.
static func money(nodes: Array, words: Array, services: WgServices, shown: bool) -> void:
	var window := nodes[0] as Control
	if window == null:
		return
	window.visible = shown
	var texts := services.texts if services != null else null
	if not shown or texts == null:
		return
	if nodes[1] != null:
		(nodes[1] as Label).text = texts.label(words[0])
	if nodes[2] != null:
		var amount := services.bag.money if services.bag != null else 0
		(nodes[2] as Label).text = texts.label(words[1], {"money": amount})
