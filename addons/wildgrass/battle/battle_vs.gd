## The sixth generation's VS as a trainer's battle starts (feature 33,
## step 9), as the reference's: over the field from the screen's opening,
## a band growing across it, the trainers' artworks over it (the screen's
## trainer pictures, and the small ones it holds), until it fades as the
## trainers send their first out. The engine's draws a plain backdrop and
## band; a look of its own extends it to draw it its own way.
class_name WgBattleVs
extends Control

## The band's middle, the height it grows from, how much it grows past its
## height and when: after `BAND_WAIT`, past its height in `BAND_GROW`,
## seen in `BAND_SHOW`, back to its height in `BAND_SETTLE`.
const BAND_Y := 90.0
const BAND_FROM := 0.1
const BAND_OVER := 1.25
const BAND_WAIT := 0.1
const BAND_GROW := 0.4
const BAND_SHOW := 0.2
const BAND_SETTLE := 0.1

## The engine's: its backdrop, its band and the band's height.
@export var backdrop := Color(0.09, 0.11, 0.22)
@export var band := Color(0.75, 0.8, 1.0, 0.45)
@export var band_height := 96.0

## The seconds since the screen opened, drawn.
var seconds := 0.0
## The trainers' small artworks, sliding in first.
var smalls: Array[Sprite2D] = []


## The band `at` seconds from the screen's opening: its height's zoom and
## its alpha.
static func band_at(at: float) -> Vector2:
	if at < BAND_WAIT:
		return Vector2(BAND_FROM, BAND_FROM)
	var grown := at - BAND_WAIT
	var alpha := minf(grown / BAND_SHOW, 1.0)
	if grown < BAND_GROW:
		return Vector2(lerpf(BAND_FROM, BAND_OVER, grown / BAND_GROW), alpha)
	var settled := minf((grown - BAND_GROW) / BAND_SETTLE, 1.0)
	return Vector2(lerpf(BAND_OVER, 1.0, settled), 1.0)


## Holds a small artwork for each of `pictures`, standing on its middle's
## foot, hidden for none; the ones held before let go.
func hold(pictures: Array[Texture2D]) -> void:
	for small in smalls:
		small.free()
	smalls.clear()
	for picture in pictures:
		var small := Sprite2D.new()
		small.centered = false
		small.texture = picture
		small.visible = picture != null
		var picture_size := picture.get_size() if picture != null else Vector2.ZERO
		small.offset = Vector2(-picture_size.x / 2.0, -picture_size.y)
		add_child(small)
		smalls.append(small)


## Draws it `at` seconds from the screen's opening.
func show_at(at: float) -> void:
	seconds = at
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), backdrop)
	var grown := band_at(seconds)
	var height := band_height * grown.x
	var color := band
	color.a *= grown.y
	draw_rect(Rect2(0.0, BAND_Y - height / 2.0, size.x, height), color)
