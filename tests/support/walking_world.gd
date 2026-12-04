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
var hooks: Hooks
var screens: ScreenRegistry
var maps: Maps
var tiles: Tiles
var walkers: Walkers
var particles: Particles
var player_look: PlayerLooks
var followers: Followers
var dialogue: Dialogue
var texts: Texts
var story: Story
var quests: Quests
var items: Items
var bag: Bag
var clock: Clock
var save: Save
var menu: Menu
var item_effects: ItemEffects
## Its engine options are added by the tests that need them, once their
## configs are written.
var options: Options
## Its `title` screen is registered by the tests that show it.
var title: Title
var species: SpeciesData
var types: Types
var moves: Moves
var abilities: Abilities
var natures: Natures
var trainer: Trainer
var pokemon: PokemonMaker
var party: Party
var screen: Screen
## Its save part and summary are added by the tests that need them.
var pokedex: Pokedex
var encounters: Encounters
var battles: Battles
var events: Events
## Its players are added under the world's root.
var audio: Audio
## Its save part is added by the tests that need it.
var daytime: Daytime
## Its save part is added by the tests that need it.
var berries: Berries
var weather: Weather
var grass: TallGrass
var footprints: Footprints
var reflections: Reflections
var zones: Zones
var debug: Debug
var debug_tools: EngineTools
var logger: Log
## The paths of this world: missing assets are reported there.
var paths: Paths
var config: ConfigRegistry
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
	logger = Log.new()
	logger.echo = false
	# A local array: a lambda reaching `self` would keep this world alive.
	var lines: Array[String] = []
	logged = lines
	logger.logged.connect(func(level: Log.Level, _channel: StringName, message: String) -> void:
		lines.append("%s %s" % [Log.Level.keys()[level], message]))
	config = ConfigRegistry.new(Paths.new(false), logger)
	config.register(&"display", WgDisplayConfig, "display")
	config.register(&"map", WgMapConfig, "map")
	config.register(&"movement", WgMovementConfig, "movement")
	config.register(&"dialogue", WgDialogueConfig, "dialogue")
	config.register(&"language", WgLanguageConfig, "language")
	config.register(&"bag", WgBagConfig, "bag")
	config.register(&"save", WgSaveConfig, "save")
	config.register(&"options", WgOptionsConfig, "options")
	config.register(&"menu", WgMenuConfig, "menu")
	config.register(&"title", WgTitleConfig, "title")
	config.register(&"pokemon", WgPokemonConfig, "pokemon")
	config.register(&"party", WgPartyConfig, "party")
	config.register(&"summary", WgSummaryConfig, "summary")
	config.register(&"pokedex", WgPokedexConfig, "pokedex")
	config.register(&"encounters", WgEncountersConfig, "encounters")
	config.register(&"battle", WgBattleConfig, "battle")
	config.register(&"audio", WgAudioConfig, "audio")
	config.register(&"daytime", WgDaytimeConfig, "daytime")
	config.register(&"berries", WgBerriesConfig, "berries")
	config.register(&"footprints", WgFootprintsConfig, "footprints")
	config.register(&"reflections", WgReflectionsConfig, "reflections")
	config.register(&"debug", WgDebugConfig, "debug")
	hooks = Hooks.new()
	root = Node2D.new()
	parent.add_child(root)
	# Screens show at the game's size: 320×240.
	screen_layer = Control.new()
	screen_layer.size = Vector2(320, 240)
	root.add_child(screen_layer)
	screens = ScreenRegistry.new(logger, screen_layer)
	screens.register(&"transition_none", "res://addons/wildgrass/maps/transitions/none.tscn")
	screens.register(&"transition_dissolve", "res://addons/wildgrass/maps/transitions/dissolve.tscn")
	screens.register(&"splash", "res://addons/wildgrass/title/splash_screen.tscn")
	screens.register(&"language_choice", "res://addons/wildgrass/title/language_choice_screen.tscn")
	screens.register(&"message_box", "res://addons/wildgrass/dialogue/message_box.tscn")
	screens.register(&"naming", "res://addons/wildgrass/naming/naming_screen.tscn")
	screens.register(&"item_reveal", "res://addons/wildgrass/bag/item_reveal.tscn")
	screens.register(&"bag", "res://addons/wildgrass/bag/bag_screen.tscn")
	screens.register(&"shortcuts", "res://addons/wildgrass/bag/shortcuts_screen.tscn")
	screens.register(&"party", "res://addons/wildgrass/party/party_screen.tscn")
	screens.register(&"save", "res://addons/wildgrass/save/save_screen.tscn")
	screens.register(&"save_slots", "res://addons/wildgrass/save/save_slots_screen.tscn")
	screens.register(&"menu", "res://addons/wildgrass/menu/menu_screen.tscn")
	screens.register(&"options", "res://addons/wildgrass/options/options_screen.tscn")
	screens.register(&"location_banner", "res://addons/wildgrass/maps/location_banner.tscn")
	screens.register(&"debug", "res://addons/wildgrass/debug/debug_screen.tscn")
	screens.register(&"species_view", "res://addons/wildgrass/debug/species_view_screen.tscn")
	var host := Node2D.new()
	root.add_child(host)
	maps = Maps.new(Paths.new(false), logger, config, hooks, screens, host)
	tiles = Tiles.new(logger, config, hooks, maps)
	walkers = Walkers.new(logger, config, hooks, screens, maps, tiles)
	texts = Texts.new(Paths.new(false), logger, config, hooks)
	story = Story.new(logger, hooks, maps)
	texts.add_placeholder("flag", story.flag_text)
	texts.add_placeholder("value", story.value_text)
	quests = Quests.new(logger, hooks, Paths.new(false))
	paths = Paths.new(false)
	zones = Zones.new(paths, logger, maps, screens, texts, screen_layer)
	zones.config = config
	items = Items.new(paths, logger, config)
	species = SpeciesData.new(paths, logger)
	types = Types.new(paths, logger)
	moves = Moves.new(paths, logger)
	abilities = Abilities.new(paths, logger)
	natures = Natures.new(paths, logger)
	battles = Battles.new(logger, config, types, moves)
	pokedex = Pokedex.new(paths, logger, config, species)
	bag = Bag.new(logger, hooks, items, quests)
	trainer = Trainer.new(logger, texts)
	pokemon = PokemonMaker.new(logger, config, species, natures, moves, bag, trainer, zones)
	party = Party.new(logger, config, pokemon, pokedex, hooks)
	hooks.add(&"story_term", &"wildgrass_party", party.read_term)
	party.screens = screens
	party.story = story
	dialogue = Dialogue.new(logger, config, hooks, screens, maps, texts)
	item_effects = ItemEffects.new(dialogue, moves, natures, config, bag)
	item_effects.add_to(items)
	item_effects.party = party
	items.pokemon_user = party.use_item
	walkers.dialogue = dialogue
	walkers.story = story
	walkers.bag = bag
	bag.texts = texts
	encounters = Encounters.new(paths, logger, config, maps, story, species, tiles, hooks, pokedex, dialogue)
	walkers.encounters = encounters
	events = Events.new(paths, logger, hooks, maps, story, walkers, clock)
	events.bag = bag
	events.items = items
	events.moves = moves
	events.dialogue = dialogue
	events.texts = texts
	events.party = party
	events.pokemon = pokemon
	events.trainer = trainer
	events.species = species
	screen = Screen.new(logger, config)
	events.screen = screen
	followers = Followers.new(logger, hooks, maps, walkers, species)
	followers.watch_party(party)
	events.followers = followers
	particles = Particles.new(paths, logger, walkers)
	events.particles = particles
	player_look = PlayerLooks.new(maps, trainer)
	events.player_look = player_look
	grass = TallGrass.new(hooks, walkers, tiles)
	footprints = Footprints.new(paths, config, maps, walkers, tiles)
	reflections = Reflections.new(config, walkers, tiles)
	audio = Audio.new(paths, logger, config, species, root)
	party.screen_services = {"bag": bag, "dialogue": dialogue, "texts": texts, "items": items, "moves": moves, "audio": audio, "screens": screens,
		"species": species, "types": types, "abilities": abilities, "natures": natures, "zones": zones, "pokedex": pokedex, "maker": pokemon, "config": config}
	events.audio = audio
	particles.audio = audio
	daytime = Daytime.new(logger, config, hooks)
	daytime.follow(maps)
	berries = Berries.new(logger, config, items, bag, daytime)
	berries.follow(maps, events, dialogue)
	events.berries = berries
	items.add_use(&"watering_can", berries.use_watering_can)
	weather = Weather.new(paths, logger)
	weather.daytime = daytime
	weather.follow(maps)
	events.weather = weather
	party.evolutions.daytime = daytime
	daytime.story = story
	encounters.party = party
	encounters.weather = weather
	events.encounters = encounters
	encounters.items = items
	encounters.bag = bag
	items.add_use(&"repel", encounters.use_repel)
	items.add_use(&"event", events.use_item)
	party.evolutions.weather = weather
	party.evolutions.maps = maps
	party.evolutions.story = story
	audio.follow(maps)
	story.add_tags(dialogue)
	bag.add_tags(dialogue, screens)
	clock = Clock.new()
	events.clock = clock
	save = Save.new(paths, logger, config, hooks)
	save.add_part(&"story", story.state, story.restore, story.reset)
	save.add_part(&"quests", quests.state, quests.restore, quests.reset)
	save.add_part(&"bag", bag.state, bag.restore, bag.reset)
	save.add_part(&"clock", clock.state, clock.restore, clock.reset)
	save.add_part(&"map", walkers.map_state, walkers.restore_map, walkers.reset_map, walkers.check_map)
	hooks.add(&"save_summary", &"wildgrass_clock", clock.save_summary)
	hooks.add(&"save_summary", &"wildgrass_map", walkers.map_summary)
	menu = Menu.new(logger, screens, story)
	menu.services = {"bag": bag, "dialogue": dialogue, "texts": texts, "save": save, "audio": audio}
	walkers.menu = menu
	menu.add_entry(&"exit", "wg.menu.exit", menu.exit)
	menu.add_entry(&"bag", "wg.menu.bag", menu.open_bag, "!bag_locked")
	menu.add_entry(&"save", "wg.menu.save", menu.open_save, "!save_disabled")
	options = Options.new(paths, logger, config)
	options.file_path = sandbox.root + "options.json"
	menu.services["options"] = options
	menu.add_entry(&"options", "wg.menu.options", menu.open_options, "", &"save")
	title = Title.new(paths, logger, config, screens, story, maps, dialogue, save, options, texts)
	title.audio = audio
	audio.follow_game(screens, dialogue, save, bag, items)
	debug = Debug.new(logger, config, screens)
	debug.services = {"dialogue": dialogue, "texts": texts, "species": species, "screens": screens}
	debug_tools = EngineTools.new(debug, {
		"texts": texts, "dialogue": dialogue, "bag": bag, "items": items, "quests": quests, "maps": maps,
		"daytime": daytime, "weather": weather, "pokedex": pokedex, "species": species, "clock": clock,
		"encounters": encounters, "followers": followers, "save": save, "hooks": hooks, "screens": screens,
	})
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
func walker(cell: Vector2i, controller: WgWalkerController = null, frames: SpriteFrames = null) -> WgWalker:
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
