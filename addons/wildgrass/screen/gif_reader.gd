@tool
## Reads a GIF file into a `WgAnimatedPicture` (feature 21, step 4), each
## frame drawn whole as the reference's reader draws it: on what the frame
## before left, cleared or put back as that frame asked; a colour of a
## frame's own table, else the file's; its transparent colour leaving what
## lies under it. A frame with no time given shows a second. The file's
## loop count is not read: a picture shown loops until held.

const _TRAILER := 0x3b
const _EXTENSION := 0x21
const _IMAGE := 0x2c
const _GRAPHIC_CONTROL := 0xf9
## What a frame asks of the next (its disposal): its part cleared, or the
## picture put back as it was before it (4 is an old writer's 3).
const _CLEAR := 2
const _RESTORE := 3
const _OLD_RESTORE := 4
## Screen sizes old writers gave instead of the picture's: the frames' own
## extent is taken, as the reference's reader does.
const _SCREEN_SIZES: Array[Vector2i] = [
	Vector2i(640, 480),
	Vector2i(640, 512),
	Vector2i(800, 600),
	Vector2i(1024, 768),
	Vector2i(1280, 1024),
	Vector2i(1600, 1200),
]
const _BIGGEST := 2048
const _MAX_CODES := 4096


## The GIF file `source` read and saved as `target`, a resource: what the
## engine's import does. `ERR_FILE_CORRUPT` if it is not a GIF with a frame.
static func save(source: String, target: String) -> Error:
	var made := read(FileAccess.get_file_as_bytes(source))
	return ResourceSaver.save(made, target) if made != null else ERR_FILE_CORRUPT


## The animation in `bytes`, a GIF file; null if they are not one or hold no
## frame.
static func read(bytes: PackedByteArray) -> WgAnimatedPicture:
	if bytes.size() < 13 or bytes.slice(0, 3).get_string_from_ascii() != "GIF":
		return null
	var size := Vector2i(bytes.decode_u16(6), bytes.decode_u16(8))
	if (
		size in _SCREEN_SIZES
		or size.x == 0
		or size.y == 0
		or size.x > _BIGGEST
		or size.y > _BIGGEST
	):
		size = Vector2i.ONE
	var flags := bytes[10]
	var background := bytes[11]
	var at := 13
	var table := _default_table()
	if flags & 0x80:
		table = _table(bytes, at, 2 << (flags & 7))
		at += 3 * (2 << (flags & 7))
	var frames: Array[Dictionary] = []
	var control := {}
	while at < bytes.size() and bytes[at] != _TRAILER:
		if bytes[at] == _EXTENSION and at + 1 < bytes.size():
			if bytes[at + 1] == _GRAPHIC_CONTROL and at + 7 < bytes.size():
				control = {
					"disposal": (bytes[at + 3] >> 2) & 7,
					"transparent": bytes[at + 6] if bytes[at + 3] & 1 else -1,
					"delay": bytes.decode_u16(at + 4),
				}
			at = _after_blocks(bytes, at + 2)
		elif bytes[at] == _IMAGE and at + 10 < bytes.size():
			var frame := _frame(bytes, at, table, control)
			if frame.is_empty():
				break
			frames.append(frame)
			size = size.max(frame["rect"].end)
			at = frame["next"]
			control = {}
		else:
			break
	if frames.is_empty():
		return null
	return _drawn(frames, size, background)


## One frame read at `at` (an image block): its rectangle, its colours'
## indices, its table, what it asks; empty if cut short.
static func _frame(
	bytes: PackedByteArray, at: int, table: PackedInt32Array, control: Dictionary
) -> Dictionary:
	var rect := Rect2i(
		bytes.decode_u16(at + 1),
		bytes.decode_u16(at + 3),
		bytes.decode_u16(at + 5),
		bytes.decode_u16(at + 7)
	)
	var flags := bytes[at + 9]
	at += 10
	var own := table
	if flags & 0x80:
		own = _table(bytes, at, 2 << (flags & 7))
		at += 3 * (2 << (flags & 7))
	if at >= bytes.size():
		return {}
	var data := PackedByteArray()
	var next := _after_blocks(bytes, at + 1, data)
	var disposal: int = control.get("disposal", 0)
	return {
		"rect": rect,
		"indices": _decoded(data, bytes[at], rect.get_area()),
		"interlaced": flags & 0x40 != 0,
		"table": own,
		"transparent": control.get("transparent", -1),
		"disposal": _RESTORE if disposal == _OLD_RESTORE else disposal,
		"seconds": control.get("delay", 100) / 100.0,
		"next": next,
	}


## The frames drawn whole, one after another, as the reference's reader.
static func _drawn(frames: Array[Dictionary], size: Vector2i, background: int) -> WgAnimatedPicture:
	var images: Array[Image] = []
	var seconds := PackedFloat64Array()
	var canvas := PackedInt32Array()
	canvas.resize(size.x * size.y)
	var before_it := PackedInt32Array()
	for index in frames.size():
		var frame := frames[index]
		if index > 0:
			var before := frames[index - 1]
			if before["disposal"] == _CLEAR:
				var colour: int = 0 if before["transparent"] >= 0 else before["table"][background]
				_fill(canvas, size.x, before["rect"], colour)
			elif before["disposal"] == _RESTORE:
				canvas = before_it
		if frame["disposal"] == _RESTORE:
			before_it = canvas.duplicate()
		_lay(canvas, size.x, frame)
		images.append(
			Image.create_from_data(
				size.x, size.y, false, Image.FORMAT_RGBA8, canvas.to_byte_array()
			)
		)
		seconds.append(frame["seconds"])
	return WgAnimatedPicture.from_frames(images, seconds)


## Frame `frame`'s colours on `canvas`, row by row (interlaced: by the
## file's four passes), its transparent colour left out.
static func _lay(canvas: PackedInt32Array, width: int, frame: Dictionary) -> void:
	var rect: Rect2i = frame["rect"]
	var indices: PackedByteArray = frame["indices"]
	var table: PackedInt32Array = frame["table"]
	var transparent: int = frame["transparent"]
	var count := indices.size()
	var read := 0
	for y in rect.size.y:
		var row: int = _interlaced(rect.size.y, y) if frame["interlaced"] else y
		var to := (rect.position.y + row) * width + rect.position.x
		for x in rect.size.x:
			if read >= count:
				return
			var index := indices[read]
			read += 1
			if index != transparent:
				canvas[to + x] = table[index]


## The row the `y`th row read lands on, in a picture of `height` rows
## interlaced.
static func _interlaced(height: int, y: int) -> int:
	if y * 8 < height:
		return y * 8
	y -= (height + 7) / 8
	if y * 8 < height - 4:
		return y * 8 + 4
	y -= (height + 3) / 8
	if y * 4 < height - 2:
		return y * 4 + 2
	y -= (height + 1) / 4
	return y * 2 + 1


## The colour indices in `data`, compressed with `minimum` bits, read until
## `area` are there (the last run may pass it); fewer if the data ends first.
static func _decoded(data: PackedByteArray, minimum: int, area: int) -> PackedByteArray:
	if minimum < 1 or minimum > 11:
		return PackedByteArray()
	var out := PackedByteArray()
	# Room for the last code's run past `area`.
	out.resize(area + _MAX_CODES + 1)
	var clear := 1 << minimum
	var end := clear + 1
	var prefix := PackedInt32Array()
	prefix.resize(_MAX_CODES)
	var suffix := PackedByteArray()
	suffix.resize(_MAX_CODES)
	var first := PackedByteArray()
	first.resize(_MAX_CODES)
	var lengths := PackedInt32Array()
	lengths.resize(_MAX_CODES)
	for code in clear:
		suffix[code] = code
		first[code] = code
		lengths[code] = 1
	var width := minimum + 1
	var next := clear + 2
	var previous := -1
	var written := 0
	var bits := 0
	var held := 0
	var at := 0
	while written < area:
		while held < width and at < data.size():
			bits |= data[at] << held
			held += 8
			at += 1
		if held < width:
			break
		var code := bits & ((1 << width) - 1)
		bits >>= width
		held -= width
		if code == clear:
			width = minimum + 1
			next = clear + 2
			previous = -1
			continue
		if code == end:
			break
		var shown := code
		if code >= next:
			if previous < 0 or code > next:
				break
			shown = previous
		var length: int = lengths[shown]
		var link := shown
		for place in range(written + length - 1, written - 1, -1):
			out[place] = suffix[link]
			link = prefix[link]
		written += length
		if code >= next:
			out[written] = first[previous]
			written += 1
		if previous >= 0 and next < _MAX_CODES:
			prefix[next] = previous
			suffix[next] = first[shown]
			first[next] = first[previous]
			lengths[next] = lengths[previous] + 1
			next += 1
			if next == 1 << width and width < 12:
				width += 1
		previous = code
	out.resize(written)
	return out


## Where the data blocks starting at `at` end; their bytes added to `into`.
static func _after_blocks(bytes: PackedByteArray, at: int, into := PackedByteArray()) -> int:
	while at < bytes.size() and bytes[at] != 0:
		var length := bytes[at]
		into.append_array(bytes.slice(at + 1, at + 1 + length))
		at += length + 1
	return at + 1


## A table of `count` colours read at `at`, opaque; the colours past it
## clear.
static func _table(bytes: PackedByteArray, at: int, count: int) -> PackedInt32Array:
	var made := PackedInt32Array()
	made.resize(256)
	for index in mini(count, (bytes.size() - at) / 3):
		var colour := bytes.slice(at + index * 3, at + index * 3 + 3)
		colour.append(255)
		made[index] = colour.decode_s32(0)
	return made


## The table of a file with none: black, white, the rest clear.
static func _default_table() -> PackedInt32Array:
	var made := PackedInt32Array()
	made.resize(256)
	made[0] = PackedByteArray([0, 0, 0, 255]).decode_s32(0)
	made[1] = -1
	return made


static func _fill(canvas: PackedInt32Array, width: int, rect: Rect2i, colour: int) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			canvas[y * width + x] = colour
