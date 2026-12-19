## Takes the engine's and the game's tags out of a message, leaving Godot's
## BBCode to the label.
extends RefCounted

## Tags the engine acts on itself; `picture` is written in the text before
## (a picture in a line, `WgMessageBox`), left out where nothing shows it.
const ENGINE_TAGS: Array[String] = ["page", "pause", "picture", "speed", "wait"]
## Tag names of Godot's BBCode: never taken by a game.
const BBCODE_TAGS: Array[String] = [
	"b",
	"i",
	"u",
	"s",
	"code",
	"char",
	"p",
	"br",
	"hr",
	"center",
	"left",
	"right",
	"fill",
	"indent",
	"url",
	"hint",
	"img",
	"font",
	"font_size",
	"opentype_features",
	"otf",
	"lang",
	"table",
	"cell",
	"ul",
	"ol",
	"lb",
	"rb",
	"lrm",
	"rlm",
	"lre",
	"rle",
	"lro",
	"rlo",
	"pdf",
	"alm",
	"lri",
	"rli",
	"fsi",
	"pdi",
	"zwj",
	"zwnj",
	"wj",
	"shy",
	"color",
	"bgcolor",
	"fgcolor",
	"outline_size",
	"outline_color",
	"dropcap",
	"wave",
	"tornado",
	"shake",
	"fade",
	"rainbow",
	"pulse",
]

## A choice's font colours but the disabled one's: a colour its words give.
const CHOICE_COLORS: Array[StringName] = [
	&"font_color",
	&"font_pressed_color",
	&"font_hover_color",
	&"font_focus_color",
	&"font_hover_pressed_color"
]

static var _pattern: RegEx


## Returns `text`, the message without the tags of the engine and of
## `game_tags`; `tags`, each `{"index": in text, "name", "value"}`, in order;
## `unknown`, the names of tags that are neither those, BBCode, nor
## `effect_tags` (custom effects of the label). `[page]` leaves a line break.
static func split(message: String, game_tags: Array, effect_tags: Array) -> Dictionary:
	if _pattern == null:
		_pattern = RegEx.create_from_string("\\[(/?)(\\w+)([^\\]]*)\\]")
	var text := ""
	var tags: Array[Dictionary] = []
	var unknown := PackedStringArray()
	var from := 0
	for found: RegExMatch in _pattern.search_all(message):
		var tag_name := found.get_string(2)
		var ours := (
			found.get_string(1).is_empty() and (tag_name in ENGINE_TAGS or tag_name in game_tags)
		)
		if not ours:
			if (
				tag_name not in BBCODE_TAGS
				and tag_name not in effect_tags
				and tag_name not in unknown
			):
				unknown.append(tag_name)
			continue
		text += message.substr(from, found.get_start() - from)
		from = found.get_end()
		var rest := found.get_string(3)
		if tag_name == "page" and not text.is_empty() and not text.ends_with("\n"):
			text += "\n"
		tags.append(
			{
				"index": text.length(),
				"name": tag_name,
				"value": rest.substr(1) if rest.begins_with("=") else ""
			}
		)
	text += message.substr(from)
	return {"text": text, "tags": tags, "unknown": unknown}


## The tags of the custom effects of `label`, as each names its own in its
## `bbcode` field.
static func effect_tags(label: RichTextLabel) -> Array:
	var names := []
	for effect: Variant in label.custom_effects:
		# A game's effect names its tag in its own `bbcode` field.
		var made: Object = effect if effect is RichTextEffect else null
		if made != null and made.get(&"bbcode") != null:
			names.append(str(made.get(&"bbcode")))
	return names


## A choice as a `Button` or a `Label` writes it: `text`, its BBCode read
## (`[lb]` a bracket, the tags gone); `color`, the colour its first
## `[color]` gives the whole choice, as the reference colours one; null
## without.
static func choice(words: String) -> Dictionary:
	var reader := RichTextLabel.new()
	reader.bbcode_enabled = true
	reader.text = words
	var text := reader.get_parsed_text()
	reader.free()
	var color: Variant = null
	var at := words.find("[color=")
	if at >= 0 and words.find("]", at) > at:
		var named := words.substr(at + 7, words.find("]", at) - at - 7).strip_edges()
		if Color.html_is_valid(named) or Color.from_string(named, Color.TRANSPARENT).a > 0.0:
			color = Color.from_string(named, Color.WHITE)
	return {"text": text, "color": color}


## Writes choice `words` on `button` (`choice()`): its BBCode read, in the
## colour it gives, if any.
static func write_choice(button: Button, words: String) -> void:
	var written := choice(words)
	button.text = written["text"]
	if written["color"] != null:
		for font_color: StringName in CHOICE_COLORS:
			button.add_theme_color_override(font_color, written["color"])
