## A map overlay (feature 48): a full-screen effect over the map, drawn by
## its `shader` from the settings below; each preset's shader reads those
## it needs. `Wildgrass.overlays.start()` gives the one showing, a copy of
## its preset: a change shows at the next frame and is kept by the save. A
## map's own fog (`WgMap.fog`) is one too. Purely visual: the game goes on
## the same under it.
class_name WgOverlay
extends Resource

## How its colour lies on the map: mixed, added, taken away, multiplied,
## RPG Maker's overlay or screen. With `OVERLAY` and `SCREEN`, `opacity`
## alone says how much shows, as the reference's.
enum Blend { NORMAL, ADD, SUBTRACT, MULTIPLY, OVERLAY, SCREEN }

## Draws it: a `canvas_item` shader reading the screen under it.
@export var shader: Shader
@export var blend := Blend.NORMAL
## 0 to 1.
@export_range(0.0, 1.0) var opacity := 1.0
## Its clock holds: what moves stands still.
@export var paused := false
## Its colour: the fog's, the ripple's tint, the rays'.
@export var color := Color.WHITE
## How clear the middle of the screen stays, so the player shows: the
## overlay's share is the distance to the middle (in screen fractions)
## times this, at most 1; 0, none: the overlay everywhere.
@export var clear_middle := 0.0
## Its picture (an image's, a noise), and the water's colour gradient.
@export var picture: Texture2D
@export var gradient: Texture2D
## How far its picture drifts each second, in game pixels.
@export var drift := Vector2.ZERO
## True: its picture lies on the map, at `zoom`, moving `map_speed` as far
## as the map does (0.5: half as far); false: stretched over the screen.
@export var on_map := false
@export var zoom := 1.0
@export var map_speed := 1.0
## Where a ripple starts: this cell of the map, or the player's when
## `at_player`.
@export var point := Vector2i.ZERO
@export var at_player := false
## RPG Maker's tone on its colour: red, green, blue added (-255 to 255),
## gray (0 to 255).
@export var tone := Vector4.ZERO

## The preset it was started from (`WgOverlaysService.start()`); empty for
## a map's fog.
var preset := &""
