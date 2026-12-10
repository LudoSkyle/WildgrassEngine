## The services walkers and dialogue need, built for one test, with a map to
## walk on.
extends RefCounted

const Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const Log := preload("res://addons/wildgrass/core/log/log.gd")
const ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const Maps := preload("res://addons/wildgrass/maps/maps.gd")
const Tiles := preload("res://addons/wildgrass/tiles/tiles.gd")
const Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
const Followers := preload("res://addons/wildgrass/walking/followers.gd")
const Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const Texts := preload("res://addons/wildgrass/texts/texts.gd")
const Story := preload("res://addons/wildgrass/story/story.gd")
const Quests := preload("res://addons/wildgrass/story/quests.gd")
const Items := preload("res://addons/wildgrass/bag/items.gd")
const Bag := preload("res://addons/wildgrass/bag/bag.gd")
const Clock := preload("res://addons/wildgrass/core/clock/clock.gd")
const Save := preload("res://addons/wildgrass/save/save.gd")
const Menu := preload("res://addons/wildgrass/menu/menu.gd")
const ItemEffects := preload("res://addons/wildgrass/party/item_effects.gd")
const Options := preload("res://addons/wildgrass/options/options.gd")
const Title := preload("res://addons/wildgrass/title/title.gd")
const SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const Types := preload("res://addons/wildgrass/pokemon/types.gd")
const Moves := preload("res://addons/wildgrass/pokemon/moves.gd")
const Abilities := preload("res://addons/wildgrass/pokemon/abilities.gd")
const Natures := preload("res://addons/wildgrass/pokemon/natures.gd")
const Trainer := preload("res://addons/wildgrass/party/trainer.gd")
const PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
const Party := preload("res://addons/wildgrass/party/party.gd")
const Screen := preload("res://addons/wildgrass/screen/screen.gd")
const Pokedex := preload("res://addons/wildgrass/pokedex/pokedex.gd")
const Encounters := preload("res://addons/wildgrass/wild/encounters.gd")
const Battles := preload("res://addons/wildgrass/battle/battles.gd")
const Audio := preload("res://addons/wildgrass/audio/audio.gd")
const Daytime := preload("res://addons/wildgrass/daytime/daytime.gd")
const Berries := preload("res://addons/wildgrass/berries/berries.gd")
const Weather := preload("res://addons/wildgrass/weather/weather.gd")
const TallGrass := preload("res://addons/wildgrass/life/tall_grass.gd")
const Footprints := preload("res://addons/wildgrass/life/footprints.gd")
const Reflections := preload("res://addons/wildgrass/life/reflections.gd")
const Zones := preload("res://addons/wildgrass/maps/zones.gd")
const Debug := preload("res://addons/wildgrass/debug/debug.gd")
const Events := preload("res://addons/wildgrass/events/events.gd")
const Particles := preload("res://addons/wildgrass/particles/particles.gd")
const PlayerLooks := preload("res://addons/wildgrass/walking/player_looks.gd")
const EngineTools := preload("res://addons/wildgrass/debug/engine_tools.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const T := preload("res://tests/support/tile_builder.gd")

var sandbox: Sandbox
var logged: Array[String] = []
## Where screens open.
var screen_layer: Control
## This world's services, built as the engine builds its own.
var services := WgServices.new()

var hooks: WgHooksService:
	get:
		return services.hooks

var clock: WgClockService:
	get:
		return services.clock

var texts: WgTextsService:
	get:
		return services.texts

var screens: WgScreensService:
	get:
		return services.screens

var maps: WgMapsService:
	get:
		return services.maps

var tiles: WgTilesService:
	get:
		return services.tiles

var walkers: WgWalkersService:
	get:
		return services.walkers

var events: WgEventsService:
	get:
		return services.events

var followers: WgFollowersService:
	get:
		return services.followers

var story: WgStoryService:
	get:
		return services.story

var quests: WgQuestsService:
	get:
		return services.quests

var items: WgItemsService:
	get:
		return services.items

var bag: WgBagService:
	get:
		return services.bag

var dialogue: WgDialogueService:
	get:
		return services.dialogue

var save: WgSaveService:
	get:
		return services.save

var menu: WgMenuService:
	get:
		return services.menu

var options: WgOptionsService:
	get:
		return services.options

var title: WgTitleService:
	get:
		return services.title

var species: WgSpeciesService:
	get:
		return services.species

var types: WgTypesService:
	get:
		return services.types

var moves: WgMovesService:
	get:
		return services.moves

var abilities: WgAbilitiesService:
	get:
		return services.abilities

var natures: WgNaturesService:
	get:
		return services.natures

var trainer: WgTrainerService:
	get:
		return services.trainer

var pokemon: WgPokemonService:
	get:
		return services.pokemon

var party: WgPartyService:
	get:
		return services.party
var boxes: WgBoxesService:
	get:
		return services.boxes

var item_effects: WgItemEffectsService:
	get:
		return services.item_effects

var screen: WgScreenService:
	get:
		return services.screen

var particles: WgParticlesService:
	get:
		return services.particles

var player_look: WgPlayerLookService:
	get:
		return services.player_look

var pokedex: WgPokedexService:
	get:
		return services.pokedex

var encounters: WgEncountersService:
	get:
		return services.encounters

var battles: WgBattlesService:
	get:
		return services.battles

var audio: WgAudioService:
	get:
		return services.audio

var daytime: WgDaytimeService:
	get:
		return services.daytime

var berries: WgBerriesService:
	get:
		return services.berries

var shops: WgShopsService:
	get:
		return services.shops

var weather: WgWeatherService:
	get:
		return services.weather

var grass: WgGrassService:
	get:
		return services.grass

var footprints: WgFootprintsService:
	get:
		return services.footprints

var reflections: WgReflectionsService:
	get:
		return services.reflections

var zones: WgZonesService:
	get:
		return services.zones

var debug: WgDebugService:
	get:
		return services.debug

var debug_tools: WgDebugToolsService:
	get:
		return services.debug_tools

var logger: WgLogService:
	get:
		return services.log

## The paths of this world: missing assets are reported there.
var paths: WgPathsService:
	get:
		return services.paths

var config: WgConfigService:
	get:
		return services.config
## Parent of the maps and the screens; free it with the test.
var root: Node2D
var tile_set: TileSet


func _init(parent: Node, map_config := {}) -> void:
	sandbox = Sandbox.new()
	sandbox.use_data_folder()
	sandbox.set_setting("wildgrass/paths/saves", sandbox.root + "saves/")
	var levels := {"solid_layers": [1, 2], "edge_layers": [4, 5]}
	levels.merge(map_config, true)
	sandbox.write_json("config/map.json", levels)
	var made_log := Log.new()
	made_log.echo = false
	# A local array: a lambda reaching `self` would keep this world alive.
	var lines: Array[String] = []
	logged = lines
	made_log.logged.connect(
		func(level: Log.Level, _channel: StringName, message: String) -> void:
			lines.append("%s %s" % [Log.Level.keys()[level], message])
	)
	services.log = made_log
	services.paths = Paths.new(false)
	root = Node2D.new()
	parent.add_child(root)
	# Screens show at the game's size: 320×240.
	screen_layer = Control.new()
	screen_layer.size = Vector2(320, 240)
	root.add_child(screen_layer)
	services.build(root, screen_layer)
	options.file_path = sandbox.root + "options.json"
	# The tests open these screens, and start a battle on a wild encounter,
	# only once they register them: a screen or a battle each test chooses.
	for screen_name: StringName in [
		&"summary",
		&"level_up",
		&"move_teaching",
		&"evolution",
		&"battle",
		&"battle_transition",
		&"transition_fade",
		&"title",
		&"pokedex",
		&"pokedex_entry"
	]:
		screens.register(screen_name, "")
	encounters.start = encounters.announce
	tile_set = T.tile_set()
	hooks.add(&"map_built", &"test_world_walkers", _give_walkers)


## Walkers of a map built from its scene use this world's service, not the
## engine's.
func _give_walkers(node: Node, _map_id: StringName = &"") -> void:
	for child: Node in node.get_children():
		if child is WgWalker and (child as WgWalker).walkers == null:
			(child as WgWalker).walkers = walkers
		_give_walkers(child)


## A current map of `size` cells with an Entities node and tiles from `cells`.
func map(cells := {}, size := Vector2i(10, 10)) -> WgMap:
	var node := WgMap.new()
	node.size = size
	var entities := Node2D.new()
	entities.name = "Entities"
	node.add_child(entities)
	T.layer(node, tile_set, cells, -1)
	maps.host.add_child(node)
	maps.current = node
	return node


## A walker in the current map, a little off the centre of `cell`, that only
## moves when the test advances it. `frames`: give it a Sprite with them, and
## a Shadow.
func walker(
	cell: Vector2i, controller: WgWalkerController = null, frames: SpriteFrames = null
) -> WgWalker:
	var node := WgWalker.new()
	node.walkers = walkers
	node.position = tiles.center_of(cell) + Vector2(3, -5)
	if controller != null:
		node.add_child(controller)
	if frames != null:
		var sprite := AnimatedSprite2D.new()
		sprite.name = "Sprite"
		sprite.sprite_frames = frames
		node.add_child(sprite)
		var shadow := Sprite2D.new()
		shadow.name = "Shadow"
		node.add_child(shadow)
	maps.current.entities_node().add_child(node)
	node.set_process(false)
	return node


## Sprite frames with an animation of two frames for each name.
static func frames(names: Array[String]) -> SpriteFrames:
	var result := SpriteFrames.new()
	result.remove_animation(&"default")
	var texture := ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	for animation_name: String in names:
		result.add_animation(animation_name)
		result.add_frame(animation_name, texture)
		result.add_frame(animation_name, texture)
		result.set_animation_loop(animation_name, not animation_name.begins_with("turn"))
	return result


func cleanup() -> void:
	sandbox.cleanup()
