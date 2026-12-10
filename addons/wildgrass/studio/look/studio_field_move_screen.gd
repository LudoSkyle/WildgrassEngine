## A Pokémon using a move on the map drawn as Studio draws it (feature 36):
## five bands fading in one after the other, the player handing its Pokémon
## over (cell (3, 2) of its look's `pokecenter` sheet, at (145, 102)), the
## strobes scrolling over them, the front picture crossing from x 416 to 160
## then -96 (its foot's middle, at y 168), and all fading out, the strobes
## first and the bands last to first. Its pictures are the look's interface
## folder's `transitions/hidden_move_*`. Point `wildgrass/screens/field_move`
## to its scene.
class_name WgStudioFieldMoveScreen
extends WgFieldMoveScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

const BANDS: Array[String] = [
	"transitions/hidden_move_background_01",
	"transitions/hidden_move_background_02",
	"transitions/hidden_move_background_03",
	"transitions/hidden_move_background_04",
	"transitions/hidden_move_background_05",
]
const STROBES := "transitions/hidden_move_strobes_01"
## The player's cell on its sheet of 4 × 4 (its scene shows it at
## (145, 102)).
const CELL := Vector2i(3, 2)
## The picture's foot, in its middle: coming in, stopped, gone.
const FOOT_IN := Vector2(416, 168)
const FOOT_STOP := Vector2(160, 168)
const FOOT_OUT := Vector2(-96, 168)

## Each band's fading in, then the player's, in seconds, after `WAIT`.
const WAIT := 0.01
const BAND_FADE_IN := 0.01
const CHARACTER_FADE_IN := 0.04
## The fading out, after `WAIT`: the strobes, the player, each band.
const STROBES_FADE_OUT := 0.01
const CHARACTER_FADE_OUT := 0.01
const BAND_FADE_OUT := 0.04
## One scroll of the strobes from x -320 to 0, over and over.
const STROBES_LOOP := 0.5

var look: WgStudioLookConfig

var _bands: Array[TextureRect] = []
var _character: TextureRect
var _strobes: TextureRect
var _shown: Control


## Reads its pictures, at the game's start.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	for picture_name: String in BANDS + [STROBES]:
		_Look.picture(look_config, look_config.interface_folder, picture_name)


## The reference's smooth easing of a move: slow out, slow in.
static func smooth(x: float) -> float:
	return 1.0 - pow(cos(PI / 2.0 * pow(clampf(x, 0.0, 1.0), 1.5)), 5.0)


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config if services != null else null)
	_bands.clear()
	for at in BANDS.size():
		var band_node := get_node("Band%d" % (at + 1)) as TextureRect
		band_node.texture = _Look.picture(look, look.interface_folder, BANDS[at])
		_bands.append(band_node)
	_strobes = get_node("Strobes") as TextureRect
	_strobes.texture = _Look.picture(look, look.interface_folder, STROBES)
	_character = get_node("Character") as TextureRect
	_character.texture = _character_cell()
	# Its picture's size: a cell, or none.
	_character.reset_size()
	_shown = get_node(picture) as Control
	super._on_open(args)


## Draws it `seconds` in, as the reference's timeline.
func draw_at(seconds: float) -> void:
	var going := length() - fade_out + WAIT
	for at in BANDS.size():
		var coming := _ratio(seconds - WAIT - at * BAND_FADE_IN, BAND_FADE_IN)
		var leaving := _ratio(
			(
				seconds
				- going
				- STROBES_FADE_OUT
				- CHARACTER_FADE_OUT
				- (BANDS.size() - 1 - at) * BAND_FADE_OUT
			),
			BAND_FADE_OUT
		)
		_bands[at].modulate.a = coming * (1.0 - leaving)
	var character_in := _ratio(seconds - WAIT - BANDS.size() * BAND_FADE_IN, CHARACTER_FADE_IN)
	var character_out := _ratio(seconds - going - STROBES_FADE_OUT, CHARACTER_FADE_OUT)
	_character.modulate.a = character_in * (1.0 - character_out)
	var strobing := seconds - fade_in
	_strobes.modulate.a = (
		(1.0 if strobing >= 0.0 else 0.0) * (1.0 - _ratio(seconds - going, STROBES_FADE_OUT))
	)
	_strobes.position.x = -320.0 + 320.0 * fposmod(maxf(strobing, 0.0), STROBES_LOOP) / STROBES_LOOP
	var foot := foot_at(seconds)
	var form := pokemon.form_data() if pokemon != null else null
	_shown.position = Vector2(
		foot.x - int(_shown.size.x) / 2,
		foot.y - _shown.size.y - (form.front_offset_y if form != null else 0)
	)
	_shown.visible = strobing >= 0.0 and seconds < length() - fade_out


## Where the picture's foot is `seconds` in.
func foot_at(seconds: float) -> Vector2:
	var at := seconds - fade_in
	if at < slide_in:
		return FOOT_IN.lerp(FOOT_STOP, smooth(_ratio(at, slide_in)))
	at -= slide_in + hold
	return FOOT_STOP.lerp(FOOT_OUT, smooth(_ratio(at, slide_out)))


## Cell `CELL` of the player's `pokecenter` sheet; null without one.
func _character_cell() -> Texture2D:
	var looks: WgPlayerLookService = services.player_look if services != null else null
	var trainer: WgTrainerService = services.trainer if services != null else null
	if looks == null or looks.look == null:
		return null
	var sheet := looks.look.own_sheet(trainer != null and trainer.girl, &"pokecenter")
	if sheet == null:
		return null
	var cell := sheet.get_size() / 4.0
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(Vector2(CELL) * cell, cell)
	return atlas
