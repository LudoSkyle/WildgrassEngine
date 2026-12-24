## A message's properties in its own words (feature 4), taken out of it
## into its options: by the dialogue and by a screen writing its own
## messages (the battle's).
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")

## Properties a message may set in its own words, each language its own:
## `[speaker=Name]`, `[speaker_color=#ff8000]`, `[align=center]`,
## `[portrait=name,x,opacity,mirror]` (all but the name optional; again for
## more); `[inset=name]`, a picture inside the frame, the text beside it;
## `[style=name]`, the box's style for this message; `[money]`, the
## player's money shown beside the box; `[walk_away]`, the player may walk
## away from the message; `[narration]`, a gesture or a thought told: no
## speaker, all in italics.
const PROPERTIES: Array[String] = [
	"speaker", "speaker_color", "align", "portrait", "inset", "style"
]
const FLAGS: Array[String] = ["money", "walk_away", "narration"]
const ALIGNS: Array[String] = ["left", "center", "right"]

static var _properties: RegEx

## `text` without the properties it sets in its own words, which go into
## `options`; the last of each wins.
@warning_ignore("shadowed_global_identifier")
static func take(text: String, options: Dictionary, log: _Log) -> String:
	var result := ""
	var from := 0
	for found: RegExMatch in _pattern().search_all(text):
		result += text.substr(from, found.get_start() - from)
		from = found.get_end()
		var value := found.get_string(2)
		match found.get_string(1):
			"":
				# A flag: `[money]`.
				options[found.get_string(3)] = true
			"speaker":
				options["speaker"] = value
			"speaker_color":
				if Color.html_is_valid(value):
					options["speaker_color"] = Color.html(value)
				else:
					log.warn(&"dialogue", "speaker_color %s is not a colour" % value)
			"align":
				if value in ALIGNS:
					options["align"] = value
				else:
					log.warn(&"dialogue", "align %s is not left, center or right" % value)
			"portrait":
				var asked := _portrait_of(value, log)
				if not asked.is_empty():
					var listed: Array = WgMessageBox.portraits_of(options.get("portrait"))
					listed.append(asked)
					options["portrait"] = listed
			"inset":
				if value.strip_edges().is_empty():
					log.warn(&"dialogue", "inset has no picture")
				else:
					options["inset"] = value.strip_edges()
			"style":
				if value.strip_edges().is_empty():
					log.warn(&"dialogue", "style has no name")
				else:
					options["style"] = value.strip_edges()
	return result + text.substr(from)


## `[portrait=name,x,opacity,mirror]` as the `portrait` option; empty, logged,
## without a name.
@warning_ignore("shadowed_global_identifier")
static func _portrait_of(value: String, log: _Log) -> Dictionary:
	var parts := value.split(",")
	var asked := {"picture": parts[0].strip_edges()}
	if str(asked["picture"]).is_empty():
		log.warn(&"dialogue", "portrait %s has no picture" % value)
		return {}
	var x := parts[1].strip_edges() if parts.size() > 1 else ""
	if x.is_valid_int():
		asked["x"] = x.to_int()
	elif not x.is_empty():
		log.warn(&"dialogue", "portrait %s: x %s is not a number" % [value, x])
	var opacity := parts[2].strip_edges() if parts.size() > 2 else ""
	if opacity.is_valid_int() and opacity.to_int() >= 0 and opacity.to_int() <= 255:
		asked["opacity"] = opacity.to_int()
	elif not opacity.is_empty():
		log.warn(&"dialogue", "portrait %s: opacity %s is not 0 to 255" % [value, opacity])
	var mirror := parts[3].strip_edges() if parts.size() > 3 else ""
	if mirror == "mirror":
		asked["mirror"] = true
	elif not mirror.is_empty():
		log.warn(&"dialogue", "portrait %s: %s is not mirror" % [value, mirror])
	return asked


static func _pattern() -> RegEx:
	if _properties == null:
		_properties = RegEx.create_from_string(
			"\\[(?:(%s)=([^\\]]*)|(%s))\\]" % ["|".join(PROPERTIES), "|".join(FLAGS)]
		)
	return _properties
