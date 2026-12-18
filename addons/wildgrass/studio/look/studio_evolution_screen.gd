## A Pokémon evolving drawn as Studio draws it (feature 29): the front
## pictures centred on (160, 120) over the battle background the reference
## picks out of battle, by the system tag under the player (`BACKS`), else
## grass outside and a building inside. A screen of its own there, mixed in
## and out over 16 ticks. Point `wildgrass/screens/evolution` to its scene.
class_name WgStudioEvolutionScreen
extends WgEvolutionScreen

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")

## The background under each system tag, from the look's `battlebacks`
## folder beside its interface folder; the reference's, but snow and ice
## each their own (it swaps them).
const BACKS: Dictionary[String, String] = {
	"grass": "back_tall_grass",
	"tall_grass": "back_taller_grass",
	"cave": "back_cave",
	"mountain": "back_mount",
	"sand": "back_sand",
	"pond": "back_pond",
	"sea": "back_sea",
	"under_water": "back_under_water",
	"snow": "back_snow",
	"ice": "back_ice",
}
const OUTSIDE := "back_grass"
const INSIDE := "back_building"

var look: WgStudioLookConfig


## Reads the backgrounds, at the game's start.
static func _prepare(services: WgServices) -> void:
	var look_config := _Look.config_of(services.config)
	for picture: String in BACKS.values() + [OUTSIDE, INSIDE]:
		background_picture(look_config, picture)


## The background `picture_name` of the look's `battlebacks` folder.
static func background_picture(look_config: WgStudioLookConfig, picture_name: String) -> Texture2D:
	return _Look.picture(
		look_config,
		look_config.interface_folder.path_join("../battlebacks").simplify_path(),
		picture_name
	)


## The background's name under system tag `tag` (empty: none), `outside`
## or not.
static func background_name(tag: String, outside: bool) -> String:
	if BACKS.has(tag):
		return BACKS[tag]
	return OUTSIDE if outside else INSIDE


func _init() -> void:
	crossfade = _Look.CROSSFADE


func _on_open(args: Dictionary) -> void:
	look = _Look.config_of(services.config)
	if not args.has("background"):
		args = args.duplicate()
		args["background"] = background_picture(
			look, background_name(tag_under_player(services.maps), outside(services.maps))
		)
	super._on_open(args)


## The system tag of the cell the player stands on; empty if none.
static func tag_under_player(maps: WgMapsService) -> String:
	var player := maps.traveller as WgWalker if maps != null else null
	if player == null or player.walkers == null or player.walkers.tiles == null:
		return ""
	var tag: Variant = player.walkers.tiles.data(player.cell, &"system_tag")
	return str(tag) if tag != null else ""


## Whether the map the player is on is outside.
static func outside(maps: WgMapsService) -> bool:
	var map: WgMap = maps.current if maps != null else null
	return map != null and map.outside
