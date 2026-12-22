## The Hall of Fame drawn as Studio draws it (feature 48), from the look's
## interface folder: `hall_of_fame/black_background` behind; each type's
## background `hall_of_fame/<n>` and its row of `hall_of_fame/type_window`
## (the name's window mirrored), `n` the type's number in Studio's data;
## the silhouette in the reference's colour of that number;
## `hall_of_fame/stars`, `ball`, `male` or `female`;
## `hall_of_fame/text_window_congrats` and `text_window` for the champion's
## and the trainer's windows; the words in font 0, white with no shadow,
## the id as the reference's "ID No.: 00000". Point
## `wildgrass/screens/hall_of_fame` to its scene.
class_name WgStudioHallOfFameScreen
extends WgHallOfFameScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

const BACKGROUND := "hall_of_fame/black_background"
const TYPE_WINDOW := "hall_of_fame/type_window"
const CONGRATS_WINDOW := "hall_of_fame/text_window_congrats"
const TEXT_WINDOW := "hall_of_fame/text_window"
const STARS := "hall_of_fame/stars"
const BALL := "hall_of_fame/ball"
const MALE := "hall_of_fame/male"
const FEMALE := "hall_of_fame/female"
## A row of `type_window`'s, one a type number.
const TYPE_ROW := Vector2(184, 28)
## The reference's colour of each type number's silhouette.
const COLORS: Array[Color] = [
	Color8(0, 0, 0),
	Color8(188, 187, 187),
	Color8(224, 56, 24),
	Color8(8, 124, 248),
	Color8(248, 208, 64),
	Color8(32, 192, 80),
	Color8(125, 186, 228),
	Color8(190, 74, 39),
	Color8(178, 74, 155),
	Color8(183, 122, 36),
	Color8(78, 176, 228),
	Color8(212, 108, 170),
	Color8(176, 213, 115),
	Color8(173, 126, 94),
	Color8(136, 111, 186),
	Color8(75, 155, 217),
	Color8(172, 178, 188),
	Color8(184, 85, 140),
	Color8(221, 139, 180),
]
## Before the id, as the reference's 34:2.
const ID_WORD := "wg.card.id_word"

var look: WgStudioLookConfig


## Reads its pictures and its font, at the game's start.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for picture_name: String in [
		BACKGROUND, TYPE_WINDOW, CONGRATS_WINDOW, TEXT_WINDOW, STARS, BALL, MALE, FEMALE
	]:
		_Look.picture(look_config, look_config.interface_folder, picture_name)
	for row in range(1, COLORS.size()):
		_Look.picture(look_config, look_config.interface_folder, "hall_of_fame/%d" % row)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config if services != null else null)
	theme = _Look.text_theme(look)
	(get_node(^"Background") as TextureRect).texture = _picture(BACKGROUND)
	(get_node(champion_box) as TextureRect).texture = _picture(CONGRATS_WINDOW)
	(get_node(info_box) as TextureRect).texture = _picture(TEXT_WINDOW)
	star_sheet = _picture(STARS)
	ball_picture = _picture(BALL)
	super._on_open(args)


## The type's number in Studio's data; 0 if unknown.
func type_number(type_id: StringName) -> int:
	return int(look.type_rows.get(str(type_id), 0)) if look != null else 0


## The id as the reference's: its word, then five digits.
func id_words() -> String:
	return "%s %05d" % [_label(ID_WORD), entry.trainer_id]


## Its windows in the row of its first type.
func _show_pokemon(index: int) -> void:
	super._show_pokemon(index)
	var row := type_number(first_type(entry.team[index]))
	for box: NodePath in [welcome_box, name_box]:
		var window := AtlasTexture.new()
		window.atlas = _picture(TYPE_WINDOW)
		window.region = Rect2(Vector2(0, row * TYPE_ROW.y), TYPE_ROW)
		(get_node(box) as TextureRect).texture = window if window.atlas != null else null


func _type_picture(type_id: StringName) -> Texture2D:
	var number := type_number(type_id)
	return _picture("hall_of_fame/%d" % number) if number > 0 else null


func _type_tint(_type_id: StringName) -> Color:
	return Color.WHITE


func _silhouette_color(type_id: StringName) -> Color:
	var number := type_number(type_id)
	return COLORS[number] if number >= 0 and number < COLORS.size() else COLORS[0]


func _trainer_picture() -> Texture2D:
	return _picture(FEMALE if entry.girl else MALE)


func _picture(picture_name: String) -> Texture2D:
	return _Look.picture(look, look.interface_folder, picture_name) if look != null else null
