## How the reference measures and breaks a text (feature 27, step 5), for
## the Studio screens that place a text by its width or break it.
extends RefCounted

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

## Breaking a text, the reference counts a word a pixel wider than its ink
## (`width_of()`), and a space a pixel wider again.
const WORD_MARGIN := 1
const SPACE_MARGIN := 2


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
