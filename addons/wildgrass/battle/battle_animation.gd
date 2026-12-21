## A battle animation (feature 47): a sheet animated cell by cell, frame by
## frame, as the reference's RPG Maker animations: what the Studio import
## writes, next to its sheet. A sheet alone, named in the
## `battle_animations` config, is read as one too (`from_sheet()`): each
## of its cells in turn. The screen plays it (`battle_screen_animation.gd`).
class_name WgBattleAnimation
extends Resource

## What a cell stands on: the Pokémon the animation plays on (`USER` or
## `TARGET`, at its `anchor`), a place on the standard layout carried so
## that its user and target stand on the real ones (`BETWEEN`), or the
## screen (`SCREEN`).
enum Focus { USER, TARGET, BETWEEN, SCREEN }
## Where `USER` and `TARGET` cells stand on a picture: its centre an eighth
## of its height up, its centre, or an eighth down, as the reference's RPG
## Maker animations; or each cell's bottom on the picture's (`FOOT`), as
## its status and stat sheets.
enum Anchor { TOP, MIDDLE, BOTTOM, FOOT }
## How it plays for a foe's Pokémon: each offset turned through its focus
## (`TURN`), the cells turned too (`TURN_CELLS`), mirrored as well
## (`MIRROR`), or as it is (`NEVER`): the reference's names' `R`, `M` and
## `N` flags.
enum Reverse { TURN, TURN_CELLS, MIRROR, NEVER }
## A cell's blending.
enum Blend { NORMAL, ADD, SUBTRACT }

## The numbers of a cell, in `frames`, in this order: its pattern (the
## sheet's cell, left to right then down; `USER_PICTURE` or
## `TARGET_PICTURE`: the Pokémon's own picture), x and y from its focus,
## its zoom across and down (1: as drawn), its angle in degrees, 1 if
## mirrored, its opacity (0 to 1), its `Blend`, its `Focus`.
const CELL_FIELDS := 10
const PATTERN := 0
const X := 1
const Y := 2
const ZOOM_X := 3
const ZOOM_Y := 4
const ANGLE := 5
const MIRROR := 6
const OPACITY := 7
const BLEND := 8
const FOCUS := 9
## The patterns standing for the user's and the target's own pictures.
const USER_PICTURE := -1
const TARGET_PICTURE := -2
## A sheet's cells and frames a second, the reference's.
const SHEET_CELL := Vector2i(192, 192)
const SHEET_FPS := 20.0
## A sheet's cells drawn at half their size, as the reference draws its
## animations' cells at their usual zoom: a sheet dropped in plays as the
## same sheet imported.
const SHEET_ZOOM := 0.5

## The sheet, cut into `cell_size` cells.
@export var sheet: Texture2D
@export var cell_size := SHEET_CELL
## The sheet's cells across, left to right then down; 0: as many as its
## width holds (the reference's sheets have 5, whatever their width).
@export var columns := 0
@export var fps := SHEET_FPS
## The degrees by which the sheet's colours turn.
@export_range(0, 359) var hue := 0
@export var anchor := Anchor.MIDDLE
@export var reverse := Reverse.TURN
## Each frame's cells, `CELL_FIELDS` numbers each.
@export var frames: Array[PackedFloat32Array] = []
## At a frame (`frame`): a sound (`sound`, its `volume` and `pitch`, 1 as
## it is) and a flash (`flash`: `picture`, the Pokémon it plays on, its
## `color` fading in `seconds`; `screen`, the same over the screen; `hide`,
## the Pokémon hidden that long).
@export var timings: Array[Dictionary] = []


## The animation of a sheet alone: each of its cells of `cell` in turn, up
## to the last one not empty, centred on its Pokémon (`focus`), drawn at
## `SHEET_ZOOM`, `fps` a second, as the reference's sheets. Null without a sheet.
static func from_sheet(
	texture: Texture2D, focus := Focus.TARGET, cell := SHEET_CELL, rate := SHEET_FPS
) -> WgBattleAnimation:
	if texture == null or cell.x <= 0 or cell.y <= 0:
		return null
	var animation := WgBattleAnimation.new()
	animation.sheet = texture
	animation.cell_size = cell
	animation.fps = rate
	var columns := maxi(int(texture.get_width() / float(cell.x)), 1)
	var rows := maxi(int(texture.get_height() / float(cell.y)), 1)
	var count := _filled(texture, cell, columns, rows)
	for pattern in count:
		var drawn := cell_of(pattern, Vector2.ZERO, focus)
		drawn[ZOOM_X] = SHEET_ZOOM
		drawn[ZOOM_Y] = SHEET_ZOOM
		animation.frames.append(drawn)
	return animation


## One cell's numbers: `pattern` at `offset` from `focus`, as drawn.
static func cell_of(pattern: int, offset: Vector2, focus := Focus.TARGET) -> PackedFloat32Array:
	return PackedFloat32Array(
		[pattern, offset.x, offset.y, 1.0, 1.0, 0.0, 0.0, 1.0, Blend.NORMAL, focus]
	)


## Its length in seconds.
func length() -> float:
	return frames.size() / fps if fps > 0.0 else 0.0


## How many cells frame `frame` holds.
func cells_in(frame: int) -> int:
	if frame < 0 or frame >= frames.size():
		return 0
	@warning_ignore("integer_division")
	return frames[frame].size() / CELL_FIELDS


## The sheet's cells of `pattern` in it: its region, or an empty one.
func region_of(pattern: int) -> Rect2:
	if sheet == null or pattern < 0 or cell_size.x <= 0:
		return Rect2()
	var across := columns if columns > 0 else maxi(int(sheet.get_width() / float(cell_size.x)), 1)
	@warning_ignore("integer_division")
	var at := Vector2(pattern % across, pattern / across) * Vector2(cell_size)
	return Rect2(at, cell_size)


## The cells of a sheet up to its last one not empty, read once; all of
## them when its pixels can't be read.
static func _filled(texture: Texture2D, cell: Vector2i, columns: int, rows: int) -> int:
	var image := texture.get_image()
	var count := columns * rows
	if image == null or image.is_empty():
		return count
	if image.is_compressed():
		image.decompress()
	while count > 1:
		@warning_ignore("integer_division")
		var at := Vector2i((count - 1) % columns, (count - 1) / columns) * cell
		var region := Rect2i(at, cell).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		if region.has_area() and not image.get_region(region).is_invisible():
			break
		count -= 1
	return count
