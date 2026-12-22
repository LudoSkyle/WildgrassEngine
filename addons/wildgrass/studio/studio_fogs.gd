## RPG Maker's fogs, as a Studio project keeps them (feature 48): a
## tileset's fog and the fog commands' numbers as the engine's overlays and
## commands, in the reference's units. Shared by the maps' import and the
## events' commands.
extends RefCounted

## The reference's frames a second: its fog moves and changes once a frame.
const FRAMES := 60.0
## A fog's `sx` and `sy` move it an eighth of a unit a frame, a unit being
## half a pixel of the game's screen: `FRAMES / 16` pixels a second each.
const DRIFT := FRAMES / 16.0
## The reference's fog follows the map at half its scroll.
const MAP_SPEED := 0.5
## RPG Maker's blends of a fog, in order: normal, add, subtract.
const BLENDS: Array[WgOverlay.Blend] = [
	WgOverlay.Blend.NORMAL, WgOverlay.Blend.ADD, WgOverlay.Blend.SUBTRACT
]


## The fog of `picture` at RPG Maker's `opacity` (0 to 255), `blend` (0 to
## 2), `zoom` (a percent, at least 1) and drift `sx`, `sy`; its hue is
## ignored, as the reference's.
static func fog(
	picture: Texture2D, opacity: int, blend: int, zoom: int, sx: int, sy: int
) -> WgOverlay:
	var made := WgOverlaysService.new_map_fog(picture)
	made.opacity = clampi(opacity, 0, 255) / 255.0
	made.blend = BLENDS[blend] if blend >= 0 and blend < BLENDS.size() else BLENDS[0]
	made.zoom = maxi(zoom, 1) / 100.0
	made.drift = Vector2(sx, sy) * DRIFT
	made.map_speed = MAP_SPEED
	return made


## The seconds of a fog command's `duration`: the reference counts two
## frames for each.
static func seconds(duration: int) -> float:
	return maxi(duration, 0) * 2 / FRAMES
