## A picture that plays (feature 21, step 4), shown as a picture over the
## map: its frames, each kept as the part changed since the one before
## (lossless), and how long each shows. The engine imports a GIF as one;
## `from_frames()` makes one from images.
class_name WgAnimatedPicture
extends Resource

## Its size, in pixels.
@export var size := Vector2i.ZERO
## Where each frame's part lies: the first frame's is the whole picture; an
## empty one, nothing changed.
@export var rects: Array[Rect2i] = []
## Each part's pixels, as lossless WebP; empty where nothing changed.
@export var parts: Array[PackedByteArray] = []
## 1 where a part is laid over the frame before, its clear pixels leaving
## what is there (its pixels that changed are all opaque); 0 or none: it
## replaces what is there.
@export var overlays := PackedByteArray()
## How long each frame shows.
@export var seconds := PackedFloat64Array()


## The animation of `frames`, whole images of one size, frame `i` shown
## `frame_seconds[i]`; null if there are none, or they differ in size or
## count.
static func from_frames(
	frames: Array[Image], frame_seconds: PackedFloat64Array
) -> WgAnimatedPicture:
	if frames.is_empty() or frames.size() != frame_seconds.size():
		return null
	var made := WgAnimatedPicture.new()
	made.size = frames[0].get_size()
	made.seconds = frame_seconds.duplicate()
	var before: Image
	for frame in frames:
		if frame == null or frame.get_size() != made.size or frame.is_empty():
			return null
		var after := frame.duplicate() as Image
		after.convert(Image.FORMAT_RGBA8)
		var rect := Rect2i(Vector2i.ZERO, made.size) if before == null else _changed(before, after)
		var part := after.get_region(rect) if rect.has_area() else null
		var over := before != null and part != null and _keep_unchanged(part, before, rect)
		made.rects.append(rect)
		made.parts.append(part.save_webp_to_buffer() if part != null else PackedByteArray())
		made.overlays.append(1 if over else 0)
		before = after
	return made


## How many frames it has: none without a size.
func frame_count() -> int:
	if size.x <= 0 or size.y <= 0:
		return 0
	return mini(rects.size(), mini(parts.size(), seconds.size()))


## How long frame `index` shows, in thousandths of a second, as the
## reference counts it.
func milliseconds(index: int) -> float:
	return roundf(seconds[index] * 100_000.0) / 100.0


## Lays frame `index`'s part on `canvas` (`size`, RGBA8): the frame before
## on it, it shows that frame.
func lay(canvas: Image, index: int) -> void:
	if parts[index].is_empty():
		return
	var part := Image.new()
	if part.load_webp_from_buffer(parts[index]) != OK:
		return
	part.convert(Image.FORMAT_RGBA8)
	var whole := Rect2i(Vector2i.ZERO, part.get_size())
	if index < overlays.size() and overlays[index] == 1:
		canvas.blit_rect_mask(part, part, whole, rects[index].position)
	else:
		canvas.blit_rect(part, whole, rects[index].position)


## Clears the pixels of `part` (the region `rect` of a frame) that `before`
## shows already, if those that changed are all opaque: laid over `before`,
## it shows the frame. Their clear pixels compress to almost nothing.
static func _keep_unchanged(part: Image, before: Image, rect: Rect2i) -> bool:
	var after := part.get_data().to_int32_array()
	var under := before.get_region(rect).get_data().to_int32_array()
	for at in after.size():
		if after[at] == under[at]:
			after[at] = 0
		elif (after[at] >> 24) & 0xff != 0xff:
			return false
	part.set_data(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8, after.to_byte_array())
	return true


## The smallest rectangle holding every pixel that differs from `before` to
## `after` (RGBA8, one size); empty if none.
static func _changed(before: Image, after: Image) -> Rect2i:
	var rows := _changed_rows(before, after)
	if rows.y < rows.x:
		return Rect2i()
	var band := Rect2i(0, rows.x, after.get_width(), rows.y - rows.x + 1)
	var turned_before := before.get_region(band)
	var turned_after := after.get_region(band)
	# Turned, the band's columns are rows.
	turned_before.rotate_90(CLOCKWISE)
	turned_after.rotate_90(CLOCKWISE)
	var columns := _changed_rows(turned_before, turned_after)
	return Rect2i(columns.x, rows.x, columns.y - columns.x + 1, band.size.y)


## The first and last rows that differ; (height, -1) if none.
static func _changed_rows(before: Image, after: Image) -> Vector2i:
	var a := before.get_data()
	var b := after.get_data()
	var row := after.get_width() * 4
	var height := after.get_height()
	var first := 0
	while (
		first < height
		and a.slice(first * row, first * row + row) == b.slice(first * row, first * row + row)
	):
		first += 1
	var last := height - 1
	while (
		last > first
		and a.slice(last * row, last * row + row) == b.slice(last * row, last * row + row)
	):
		last -= 1
	return Vector2i(first, last if first < height else -1)
