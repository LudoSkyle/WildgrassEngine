## The engine's own prints in sand (feature 36), drawn in code: eight
## particles, `footprint_<way>_<foot>`, a pair of feet for each way, the left
## or the right foot ahead. A print shows nothing as its walker comes; as it
## leaves, a picture darkening the ground for half its life, then fading.
## `tools/migrate_ground_life.gd` makes a game's own from a picture.
extends RefCounted

## The ways a print shows, in the order of a ground's eight names.
const WAYS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
const WAY_NAMES: Array[String] = ["down", "left", "right", "up"]
## Where the feet are below a cell's centre, how far apart, how far one leads,
## for cells of 16 pixels.
const FEET := 4.0
const SPREAD := 3.0
const STRIDE := 2.0


## The eight prints of a `footprints` config (picture, cell, life_seconds,
## darkness) for cells of `size` pixels, by name.
static func make(footprints: Dictionary, size: int) -> Dictionary[String, WgParticle]:
	var made: Dictionary[String, WgParticle] = {}
	var cell := int(footprints.get("cell", 8))
	var life := float(footprints.get("life_seconds", 1.0))
	var darkness := float(footprints.get("darkness", 0.26))
	var sheet: Image = null
	var path := str(footprints.get("texture", ""))
	if not path.is_empty():
		var texture := load(path) as Texture2D if ResourceLoader.exists(path) else null
		sheet = texture.get_image() if texture != null else Image.load_from_file(path)
		if sheet != null:
			sheet.convert(Image.FORMAT_RGBA8)
	var scale := size / 16.0
	for way_index in WAYS.size():
		var step := Vector2(WAYS[way_index])
		var side := Vector2(-step.y, step.x)
		for foot in 2:
			var lead := -1.0 if foot == 0 else 1.0
			# Twice a cell: a foot may reach past its cell.
			var picture := Image.create(size * 2, size * 2, false, Image.FORMAT_RGBA8)
			var feet := Vector2(size, size) + Vector2(0.0, FEET * scale)
			for sign: float in [1.0, -1.0]:
				var at := feet + sign * (side * SPREAD + step * STRIDE * lead) * scale
				var mark := _foot(sheet, cell, step, side * sign)
				var corner := (at - Vector2(mark.get_size()) / 2.0).floor()
				picture.blend_rect(mark, Rect2i(Vector2i.ZERO, mark.get_size()), Vector2i(corner))
			made["footprint_%s_%d" % [WAY_NAMES[way_index], foot]] = _print(
				ImageTexture.create_from_image(picture), life, darkness
			)
	return made


## A print: nothing as its walker comes, its picture darkening the ground as
## it leaves, for half its `life`, then fading.
static func _print(picture: Texture2D, life: float, darkness: float) -> WgParticle:
	var made := WgParticle.new()
	made.enter = _state(1, [])
	made.stay = _state(1, [], true)
	var ticks := maxi(1, roundi(life * 60.0))
	var actions: Array = [
		{
			"texture": picture,
			"place": &"ground",
			"color": Color(0, 0, 0, darkness),
			"opacity": 255,
		}
	]
	for tick in range(1, ticks):
		var left := 1.0 - float(tick) / ticks
		actions.append({"opacity": roundi(255 * minf(1.0, left / 0.5))} if left < 0.5 else null)
	made.leave = _state(ticks, actions)
	return made


## One foot: the sheet's cell of its way and foot, else a small oval.
static func _foot(sheet: Image, cell: int, step: Vector2, side: Vector2) -> Image:
	if sheet != null:
		var way := 0 if step.y > 0.0 else (1 if step.x < 0.0 else (2 if step.x > 0.0 else 3))
		var foot := 0 if (side.x < 0.0 if step.x == 0.0 else side.y < 0.0) else 1
		return sheet.get_region(Rect2i((way * 2 + foot) * cell, 0, cell, cell))
	var oval := Image.create(3, 4, false, Image.FORMAT_RGBA8)
	for y in 4:
		for x in 3:
			if not ((x == 0 or x == 2) and (y == 0 or y == 3)):
				oval.set_pixel(x, y, Color.WHITE)
	return oval


static func _state(ticks: int, actions: Array, loop := false) -> WgParticleState:
	var made := WgParticleState.new()
	made.ticks = ticks
	made.actions = actions
	made.loop = loop
	return made
