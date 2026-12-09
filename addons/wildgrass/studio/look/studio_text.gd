## How the reference measures and breaks a text (feature 27, step 5), for
## the Studio screens that place a text by its width or break it.
extends RefCounted

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

## Breaking a text, the reference counts a word a pixel wider than its ink
## (`width_of()`), and a space a pixel wider again.
const WORD_MARGIN := 1
const SPACE_MARGIN := 2
## Letters blank as a space: no-break spaces, thin, figure and wide ones.
const BLANKS: Array[int] = [0xA0, 0x2007, 0x2009, 0x200A, 0x202F, 0x3000]


## How wide the reference makes `text` in font `font_id` of `look`: from its
## first letter's ink to its last letter's (a space at either end counts
## whole); Godot counts every letter's whole advance.
static func width_of(look: WgStudioLookConfig, text: String, font_id := "0") -> int:
	return ink_width(_Look.font(look, font_id), _Look.font_size(look, font_id), text)


## `width_of()`, from font `used` at `size`: 0 without a font.
static func ink_width(used: Font, size: int, text: String) -> int:
	if used == null or text.is_empty():
		return 0
	var whole := int(used.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var server := TextServerManager.get_primary_interface()
	var font_rid: RID = used.get_rids()[0]
	# A glyph is cached a pixel wider on each side than its ink. A letter
	# the font lacks (drawn by a fallback font) keeps Godot's width.
	var last := text.unicode_at(text.length() - 1)
	if not text.right(1).strip_edges().is_empty() and server.font_has_char(font_rid, last):
		var glyph := server.font_get_glyph_index(font_rid, size, last, 0)
		var ink_end := (
			int(
				(
					server.font_get_glyph_offset(font_rid, Vector2i(size, 0), glyph).x
					+ server.font_get_glyph_size(font_rid, Vector2i(size, 0), glyph).x
				)
			)
			- 1
		)
		whole += ink_end - int(server.font_get_glyph_advance(font_rid, size, glyph).x)
	var first := text.unicode_at(0)
	if not text.left(1).strip_edges().is_empty() and server.font_has_char(font_rid, first):
		var glyph := server.font_get_glyph_index(font_rid, size, first, 0)
		whole -= int(server.font_get_glyph_offset(font_rid, Vector2i(size, 0), glyph).x) + 1
	return whole


## Where a text `width` wide starts, centred in a box `box` wide at `x`, as
## the reference centres it: half the room left, rounded down.
static func centred_x(x: float, box: int, width: int) -> float:
	return x + floori((box - width) / 2.0)


## `text` broken into lines as the reference breaks a long text in `width`:
## a word goes to the next line when it would pass the width, a line break
## kept. Each word counts its ink and `WORD_MARGIN`, each space its whole
## width and `SPACE_MARGIN`: the one count that fits every break of Studio's
## pictures of the summary (step 5), the options (step 6) and the Pokédex
## (step 7). Without its font, the text as it is.
static func wrapped(look: WgStudioLookConfig, text: String, width: int, font_id := "0") -> String:
	if _Look.font(look, font_id) == null:
		return text
	var space := width_of(look, " ", font_id) + SPACE_MARGIN
	var lines: Array[String] = []
	for paragraph: String in text.split("\n"):
		var line := ""
		var x := 0
		for word: String in paragraph.split(" ", false):
			var wide := width_of(look, word, font_id) + WORD_MARGIN
			if x + wide > width and not line.is_empty():
				lines.append(line.strip_edges(false, true))
				line = ""
				x = 0
			line += word + " "
			x += wide + space
		lines.append(line.strip_edges(false, true))
	return "\n".join(lines)


## How much further than Godot the reference starts a message's text after
## one ending in `last` in font `used` at `size`: it writes the text between
## two of its markers (a color, a style, big text, a pause, a speed, a
## picture) as one, and moves on by its whole width (`text_width()`): to its
## last letter's ink, or past its last space, and a pixel for its shadow.
## Godot goes on by the last letter's advance. A letter the font lacks: 0;
## a blank one (a non-breaking space, none in the Sample's messages there)
## taken as a space.
static func marker_gap(used: Font, size: int, last: String) -> int:
	if last.strip_edges().is_empty() or last.unicode_at(0) in BLANKS:
		return 1
	var server := TextServerManager.get_primary_interface()
	var font_rid: RID = used.get_rids()[0]
	var code := last.unicode_at(0)
	if not server.font_has_char(font_rid, code):
		return 0
	# A font of one size (Studio's) draws a bigger size as that one scaled.
	var at := size
	var scale := 1
	var file := used as FontFile
	if file != null and file.fixed_size > 0:
		at = file.fixed_size
		scale = maxi(size / file.fixed_size, 1)
	var glyph := server.font_get_glyph_index(font_rid, at, code, 0)
	# A glyph is cached a pixel wider on each side than its ink.
	var ink_end := (
		int(
			(
				server.font_get_glyph_offset(font_rid, Vector2i(at, 0), glyph).x
				+ server.font_get_glyph_size(font_rid, Vector2i(at, 0), glyph).x
			)
		)
		- 1
	)
	return scale * (ink_end - int(server.font_get_glyph_advance(font_rid, at, glyph).x)) + 1


## `message` (rich text) with each of its texts but the last, between its
## tags, as wide as the reference makes it (`marker_gap()`): its last letter
## spaced by the difference. Each tag stands for one of the reference's
## markers; `[lb]` and `[rb]` are letters, an image's path is no text.
## In font `used` at `size`, at its own size in `[font_size]`, its letter
## spaced there `big_spacing` above and below too (a font in a font forgets
## the outer one's). Without a font, the message as it is.
static func spaced_as_marked(
	message: String, used: Font, size: int, big_spacing := Vector2i.ZERO
) -> String:
	if used == null:
		return message
	var runs: Array[Dictionary] = []
	var sizes: Array[int] = [size]
	var last := {}
	var at := 0
	var image := false
	while at < message.length():
		var token := message[at]
		var tag := ""
		if token == "[":
			var closing := message.find("]", at)
			if closing > at:
				token = message.substr(at, closing - at + 1)
				tag = token.substr(1, token.length() - 2)
		if tag == "lb" or tag == "rb":
			tag = ""
		if not tag.is_empty():
			if not last.is_empty():
				runs.append(last)
				last = {}
			if tag.begins_with("font_size="):
				sizes.append(tag.trim_prefix("font_size=").to_int())
			elif tag == "/font_size" and sizes.size() > 1:
				sizes.pop_back()
			elif tag.get_slice(" ", 0).get_slice("=", 0) == "img":
				image = true
			elif tag == "/img":
				image = false
		elif not image:
			var letter := {"lb": "[", "rb": "]"}.get(token.substr(1, 2), token) as String
			last = {"at": at, "token": token, "letter": letter, "sizes": sizes.size()}
			last["size"] = sizes.back()
		at += token.length()
	# The last text keeps its own width, tags after it or not.
	if last.is_empty() and not runs.is_empty():
		runs.pop_back()
	var spaced := message
	# From the end, so that each text's place holds.
	for index in range(runs.size() - 1, -1, -1):
		var run := runs[index]
		if run["letter"] == "\n":
			continue
		var gap := marker_gap(used, run["size"], run["letter"])
		if gap != 0:
			var from: int = run["at"]
			var options := "glyph_spacing=%d" % gap
			if run["sizes"] > 1 and big_spacing != Vector2i.ZERO:
				options += " top_spacing=%d bottom_spacing=%d" % [big_spacing.x, big_spacing.y]
			spaced = (
				spaced.left(from)
				+ "[font %s]%s[/font]" % [options, run["token"]]
				+ spaced.substr(from + str(run["token"]).length())
			)
	return spaced
