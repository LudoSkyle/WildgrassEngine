## A bitmap font as Studio's at 13, whose letters' advances and ink a test
## knows: each 6 wide, its ink 5 from its start; a "1" inked from its second
## pixel, 3 wide; a space 3, its cache far off as a real font's.
extends RefCounted


static func make() -> FontFile:
	var font := FontFile.new()
	font.fixed_size = 13
	var size := Vector2i(13, 0)
	font.set_cache_ascent(0, 13, 10.0)
	font.set_cache_descent(0, 13, 3.0)
	font.set_texture_image(0, size, 0, Image.create(8, 16, false, Image.FORMAT_RGBA8))
	for code in range(32, 127):
		var glyph: Array = [3, 21, 0] if code == 32 else ([6, 1, 3] if code == 49 else [6, 0, 5])
		font.set_glyph_advance(0, 13, code, Vector2(glyph[0], 0))
		font.set_glyph_offset(0, size, code, Vector2(glyph[1] - 1, -10))
		font.set_glyph_size(0, size, code, Vector2(glyph[2] + 2, 12))
		font.set_glyph_uv_rect(0, size, code, Rect2(0, 0, glyph[2] + 2, 12))
		font.set_glyph_texture_idx(0, size, code, 0)
	return font
