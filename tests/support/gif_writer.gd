## Writes small GIF files for the tests of the GIF reader (feature 21, step
## 4): a screen, a table, frames each with what it asks, compressed as a
## GIF writer compresses them.
extends RefCounted


## A GIF of `size` with the colours `table` (none: no table) and `frames`,
## each a dictionary: `rect` (`Rect2i`), `indices` (`PackedByteArray`, in
## the file's order), and as wanted `table` (its own colours), `interlaced`,
## `transparent` (an index), `disposal`, `delay` (hundredths; none: no
## control block), `minimum` (the code size, default 2), `data` (the
## compressed bytes, written as they are).
static func gif(size: Vector2i, table: Array, frames: Array, background := 0) -> PackedByteArray:
	var out := "GIF89a".to_ascii_buffer()
	out.append_array(_u16(size.x) + _u16(size.y))
	out.append_array(PackedByteArray([_table_flags(table), background, 0]))
	out.append_array(_colours(table))
	# A loop block, which the reader passes over.
	out.append_array(PackedByteArray([0x21, 0xff, 11]) + "NETSCAPE2.0".to_ascii_buffer())
	out.append_array(PackedByteArray([3, 1, 0, 0, 0]))
	for frame: Dictionary in frames:
		if frame.has("delay") or frame.has("transparent") or frame.has("disposal"):
			var flags: int = int(frame.get("disposal", 0)) << 2
			flags |= 1 if frame.has("transparent") else 0
			out.append_array(PackedByteArray([0x21, 0xf9, 4, flags]))
			out.append_array(_u16(int(frame.get("delay", 0))))
			out.append_array(PackedByteArray([int(frame.get("transparent", 0)), 0]))
		var rect: Rect2i = frame["rect"]
		out.append(0x2c)
		out.append_array(
			_u16(rect.position.x) + _u16(rect.position.y) + _u16(rect.size.x) + _u16(rect.size.y)
		)
		var own: Array = frame.get("table", [])
		out.append(_table_flags(own) | (0x40 if frame.get("interlaced", false) else 0))
		out.append_array(_colours(own))
		var minimum: int = frame.get("minimum", 2)
		out.append(minimum)
		var data: PackedByteArray = (
			frame["data"] if frame.has("data") else compressed(frame["indices"], minimum)
		)
		out.append_array(blocks(data))
	out.append(0x3b)
	return out


## `indices` compressed as a GIF writer does, with `minimum` bits: a clear
## code first, an end code last; `clear_at`: a clear code also before that
## index.
static func compressed(indices: PackedByteArray, minimum: int, clear_at := -1) -> PackedByteArray:
	var clear := 1 << minimum
	var codes := PackedInt32Array([clear])
	var widths := PackedInt32Array([minimum + 1])
	var known := {}
	var next := clear + 2
	var prefix := int(indices[0])
	for at in range(1, indices.size()):
		var index := int(indices[at])
		if at == clear_at:
			codes.append_array([prefix, clear])
			widths.append_array([_width(next, minimum), _width(next, minimum)])
			known.clear()
			next = clear + 2
			prefix = index
			continue
		var key := prefix * 256 + index
		if known.has(key):
			prefix = known[key]
			continue
		codes.append(prefix)
		widths.append(_width(next, minimum))
		if next < 4096:
			known[key] = next
			next += 1
		prefix = index
	codes.append_array([prefix, clear + 1])
	widths.append_array([_width(next, minimum), _width(next + 1, minimum)])
	return packed(codes, widths)


## `codes` packed `widths` bits each, the lowest bits first.
static func packed(codes: PackedInt32Array, widths: PackedInt32Array) -> PackedByteArray:
	var out := PackedByteArray()
	var bits := 0
	var held := 0
	for at in codes.size():
		bits |= codes[at] << held
		held += widths[at]
		while held >= 8:
			out.append(bits & 0xff)
			bits >>= 8
			held -= 8
	if held > 0:
		out.append(bits & 0xff)
	return out


## `data` cut in blocks of 255 bytes at most, then the empty block.
static func blocks(data: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	for at in range(0, data.size(), 255):
		var part := data.slice(at, at + 255)
		out.append(part.size())
		out.append_array(part)
	out.append(0)
	return out


## The bits a reader reads the next code with, the table at `next` codes.
static func _width(next: int, minimum: int) -> int:
	var width := minimum + 1
	while width < 12 and next - 1 >= 1 << width:
		width += 1
	return width


static func _table_flags(table: Array) -> int:
	if table.is_empty():
		return 0
	var bits := 0
	while 2 << bits < table.size():
		bits += 1
	return 0x80 | bits


## `table`'s colours, as many as its flags say.
static func _colours(table: Array) -> PackedByteArray:
	var out := PackedByteArray()
	if table.is_empty():
		return out
	for index in 2 << (_table_flags(table) & 7):
		var colour: Color = table[index] if index < table.size() else Color.BLACK
		out.append_array([colour.r8, colour.g8, colour.b8])
	return out


static func _u16(value: int) -> PackedByteArray:
	return PackedByteArray([value & 0xff, value >> 8])
