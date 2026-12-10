## Studio's VS of a trainer's battle (feature 33, step 9), as the
## reference's sixth generation: `transitions/battle_bg` turned 3°, going
## up the left along its own lines, back each 120 pixels; the band
## `battle_deg` grown from its row 90; `battle_halo1` still and
## `battle_halo2` going left across the screen each 0.5 s. Its pictures
## are the look's interface folder's, read as the game starts.
class_name WgStudioBattleVs
extends WgBattleVs

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

const PICTURES: Array[String] = [
	"transitions/battle_bg",
	"transitions/battle_deg",
	"transitions/battle_halo1",
	"transitions/battle_halo2",
]
## The screen's middle; the backdrop turned this many degrees; its way, a
## loop of `LOOP` seconds going `SPAN` pixels for each `TURN` of its
## loop, back every `STEP`.
const MIDDLE := Vector2(160, 120)
const ANGLE := 3.0
const LOOP := 10.0
const SPAN := 1200.0
const STEP := 120.0
## The halo going left, its width each `HALO_LOOP`.
const HALO_WIDTH := 640.0
const HALO_LOOP := 0.5

var _backdrop: Sprite2D
var _band: Sprite2D
var _halos: Array[Sprite2D] = []


## Reads its pictures, the look's config's interface folder's.
static func pictures_of(look: WgStudioLookConfig) -> Array[Texture2D]:
	var found: Array[Texture2D] = []
	for picture_name in PICTURES:
		found.append(_Look.picture(look, look.interface_folder, picture_name))
	return found


## Its pictures, under the artworks held after.
func setup(look: WgStudioLookConfig) -> void:
	var read := pictures_of(look)
	_backdrop = _part(read[0], true)
	_backdrop.rotation_degrees = ANGLE
	_band = _part(read[1], false)
	_band.offset = Vector2(0.0, -BAND_Y)
	_band.position = Vector2(0.0, BAND_Y)
	_part(read[2], false)
	for index in 2:
		_halos.append(_part(read[3], false))
	show_at(0.0)


## Where the backdrop is `at` seconds in: along its own lines, as the
## reference's.
static func backdrop_at(at: float) -> Vector2:
	# Its pixels' loop a whole number of steps, its own loop needs no wrap.
	var loop := at / LOOP
	var turned := (1.0 - cos(TAU * loop)) / 10.0 + loop
	var along := fmod(turned * SPAN, STEP)
	var way := Vector2(-cos(deg_to_rad(ANGLE)), -sin(deg_to_rad(ANGLE)))
	return MIDDLE + way * along


func show_at(at: float) -> void:
	super.show_at(at)
	if _backdrop == null:
		return
	_backdrop.position = backdrop_at(at)
	var grown := band_at(at)
	_band.scale.y = grown.x
	_band.modulate.a = grown.y
	var shift := HALO_WIDTH * fmod(at, HALO_LOOP) / HALO_LOOP
	_halos[0].position.x = -shift
	_halos[1].position.x = HALO_WIDTH - shift


func _draw() -> void:
	pass


func _part(picture: Texture2D, centered: bool) -> Sprite2D:
	var part := Sprite2D.new()
	part.texture = picture
	part.centered = centered
	add_child(part)
	return part
