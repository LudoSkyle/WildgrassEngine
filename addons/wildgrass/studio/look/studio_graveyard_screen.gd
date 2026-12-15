## The Nuzlocke mode's graveyard drawn as Studio draws it (feature 33): the
## look's interface folder's `hall_of_fame/black_background` behind, and
## `hall_of_fame/text_window` as each one's window, its words in font 0,
## white with no shadow, as the reference's Hall of Fame shows them. Point
## `wildgrass/screens/graveyard` to its scene.
class_name WgStudioGraveyardScreen
extends WgGraveyardScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

const BACKGROUND := "hall_of_fame/black_background"
const WINDOW := "hall_of_fame/text_window"

var look: WgStudioLookConfig


## Reads its pictures and its font, at the game's start.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	_Look.text_theme(look_config)
	for picture_name: String in [BACKGROUND, WINDOW]:
		_Look.picture(look_config, look_config.interface_folder, picture_name)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config if services != null else null)
	theme = _Look.text_theme(look)
	(get_node(^"Background") as TextureRect).texture = _Look.picture(
		look, look.interface_folder, BACKGROUND
	)
	(get_node(window_template) as TextureRect).texture = _Look.picture(
		look, look.interface_folder, WINDOW
	)
	super._on_open(args)
