## The engine's own particles of the Poké Radar, for a game with none of its
## own (`radar_grass`, `radar_shiny`): the cell's own tile jolting, whatever
## the tileset, blades of grass thrown up from it, and the sparkles of a
## patch that shines, drawn in code. Each stands on the tile's own layer, just
## above it: what the tile hides or leaves in front stays so.
extends RefCounted

## A turn: the grass jolts, then rests, in ticks.
const TURN := 56
## Where the tile is, in pixels of a 16-pixel cell, from each tick on.
const JOLTS: Dictionary[int, Vector2i] = {
	0: Vector2i(-2, -1),
	4: Vector2i(2, -1),
	8: Vector2i(-2, -1),
	12: Vector2i(2, -1),
	16: Vector2i(-1, 0),
	20: Vector2i.ZERO,
}
## Lit while it jolts.
const LIT := Color(1.25, 1.25, 1.25)
## The blades thrown up: where each starts and where it goes, in pixels of a
## 16-pixel cell from its middle.
const BLADES: Array[Array] = [
	[Vector2(-3, 1), Vector2(-7, -8)],
	[Vector2(0, -2), Vector2(1, -12)],
	[Vector2(3, 1), Vector2(8, -8)],
]
const BLADE_FRAMES := 5
const BLADE_TICKS := 5
## A blade, leaning right: `#` its edge, `o` its middle.
const BLADE: Array[String] = [
	"..##",
	".#o#",
	"#oo#",
	"#o#.",
	".#..",
]
const BLADE_COLOR := Color(0.72, 0.93, 0.42)
const BLADE_SHADE := Color(0.13, 0.33, 0.16)
## The sparkles: where each is, the frame it is at its largest.
const SPARKLES: Array[Array] = [
	[Vector2i(-4, -4), 1],
	[Vector2i(4, -1), 3],
	[Vector2i(-1, 4), 5],
]
const SPARKLE_FRAMES := 7
const SPARKLE_COLOR := Color(1.0, 0.96, 0.6)


## The particles of any patch, for cells of `size` pixels.
static func grass(size: int) -> Array[WgParticle]:
	var share := maxi(roundi(size / 16.0), 1)
	var jolts: Array = []
	jolts.resize(TURN)
	for tick: int in JOLTS:
		# An offset raises and moves left.
		jolts[tick] = {
			"offset_x": -JOLTS[tick].x * share,
			"offset_y": -JOLTS[tick].y * share,
			"color": Color.WHITE if JOLTS[tick] == Vector2i.ZERO else LIT,
		}
	var blades: Array = []
	blades.resize(TURN)
	for frame in BLADE_FRAMES:
		blades[frame * BLADE_TICKS] = {"texture": _blades(frame, share)}
	blades[BLADE_FRAMES * BLADE_TICKS] = {"texture": _empty(share)}
	return [
		_particle({"tile": {}, "place": &"ground"}, jolts),
		_particle({"texture": _empty(share), "place": &"ground"}, blades),
	]


## The particle a patch that shines shows over them.
static func shiny(size: int) -> Array[WgParticle]:
	var share := maxi(roundi(size / 16.0), 1)
	var actions: Array = []
	actions.resize(SPARKLE_FRAMES * 6)
	for frame in SPARKLE_FRAMES:
		actions[frame * 6] = {"texture": _sparkles(frame, share)}
	return [_particle({"texture": _empty(share), "place": &"ground"}, actions)]


## One that is set by `first`, then does `actions` over and over.
static func _particle(first: Dictionary, actions: Array) -> WgParticle:
	var made := WgParticle.new()
	made.enter = WgParticleState.new()
	made.enter.actions = [first]
	made.stay = WgParticleState.new()
	made.stay.ticks = actions.size()
	made.stay.actions = actions
	made.stay.loop = true
	return made


## A picture two cells wide, its middle the cell's.
static func _picture() -> Image:
	return Image.create(32, 32, false, Image.FORMAT_RGBA8)


static func _empty(share: int) -> Texture2D:
	return _texture(_picture(), share)


static func _blades(frame: int, share: int) -> Texture2D:
	var picture := _picture()
	var way := (frame + 1.0) / BLADE_FRAMES
	for blade: Array in BLADES:
		var from: Vector2 = blade[0]
		var to: Vector2 = blade[1]
		# Up fast, then falling a little.
		var at := from.lerp(to, way) + Vector2(0.0, 5.0 * way * way)
		var corner := Vector2i(at.round()) + Vector2i(14, 13)
		for y in BLADE.size():
			for x in BLADE[y].length():
				var mark := BLADE[y][x if to.x > from.x else BLADE[y].length() - 1 - x]
				if mark != ".":
					picture.set_pixelv(
						corner + Vector2i(x, y), BLADE_COLOR if mark == "o" else BLADE_SHADE
					)
	return _texture(picture, share)


static func _sparkles(frame: int, share: int) -> Texture2D:
	var picture := _picture()
	for sparkle: Array in SPARKLES:
		var arm := 3 - absi(frame - int(sparkle[1]))
		if arm < 0:
			continue
		var middle: Vector2i = sparkle[0]
		middle += Vector2i(16, 16)
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			for far in range(1, arm + 1):
				picture.set_pixelv(middle + way * far, SPARKLE_COLOR)
		picture.set_pixelv(middle, Color.WHITE)
	return _texture(picture, share)


static func _texture(picture: Image, share: int) -> Texture2D:
	if share > 1:
		picture.resize(32 * share, 32 * share, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(picture)
