## An egg hatching drawn as Studio draws it (feature 26): over the battle
## background the reference picks out of battle, as the evolution's
## (`WgStudioEvolutionScreen`), the egg and the Pokémon each standing on
## the screen's centre, the egg rocking on its base. A screen of its own
## there, mixed in and out over 16 ticks. Point `wildgrass/screens/hatching`
## to its scene.
class_name WgStudioHatchingScreen
extends WgHatchingScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Evolution := preload("res://addons/wildgrass/studio/look/studio_evolution_screen.gd")


## Reads the backgrounds, at the game's start.
static func _prepare(services: WgServices) -> void:
	_Evolution._prepare(services)


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	if not args.has("background"):
		args = args.duplicate()
		args["background"] = _Evolution.background_picture(
			_Look.config_of(services.config),
			_Evolution.background_name(
				_Evolution.tag_under_player(services.maps), _Evolution.outside(services.maps)
			)
		)
	super._on_open(args)
	for path: NodePath in [egg_picture, pokemon_picture]:
		stand(get_node_or_null(path) as TextureRect)
	draw_at(0.0)


## Sets `shown`, anchored on the centre and growing up, to its picture's
## width, its base on the centre, as the reference places it.
static func stand(shown: TextureRect) -> void:
	if shown == null or shown.texture == null:
		return
	var wide := shown.texture.get_width()
	shown.offset_left = -floorf(wide / 2.0)
	shown.offset_right = shown.offset_left + wide
	shown.offset_bottom = 0.0
