## Entry point of the engine: every service goes through it.
extends Node

## Emitted once the engine has started and the `engine_ready` hooks have run.
signal ready_for_game

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Display := preload("res://addons/wildgrass/core/display/display.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Clock := preload("res://addons/wildgrass/core/clock/clock.gd")
const _DataLoader := preload("res://addons/wildgrass/core/data/data_loader.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")
const _ScreenRegistry := preload("res://addons/wildgrass/core/screens/screen_registry.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _Tiles := preload("res://addons/wildgrass/tiles/tiles.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
const _Followers := preload("res://addons/wildgrass/walking/followers.gd")
const _Story := preload("res://addons/wildgrass/story/story.gd")
const _Quests := preload("res://addons/wildgrass/story/quests.gd")
const _Items := preload("res://addons/wildgrass/bag/items.gd")
const _Bag := preload("res://addons/wildgrass/bag/bag.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Save := preload("res://addons/wildgrass/save/save.gd")
const _Menu := preload("res://addons/wildgrass/menu/menu.gd")
const _Options := preload("res://addons/wildgrass/options/options.gd")
const _Studio := preload("res://addons/wildgrass/studio/studio.gd")
const _Title := preload("res://addons/wildgrass/title/title.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _Types := preload("res://addons/wildgrass/pokemon/types.gd")
const _Moves := preload("res://addons/wildgrass/pokemon/moves.gd")
const _Abilities := preload("res://addons/wildgrass/pokemon/abilities.gd")
const _Natures := preload("res://addons/wildgrass/pokemon/natures.gd")
const _Pokedex := preload("res://addons/wildgrass/pokedex/pokedex.gd")
const _Encounters := preload("res://addons/wildgrass/wild/encounters.gd")
const _Battles := preload("res://addons/wildgrass/battle/battles.gd")
const _Audio := preload("res://addons/wildgrass/audio/audio.gd")
const _Daytime := preload("res://addons/wildgrass/daytime/daytime.gd")
const _Berries := preload("res://addons/wildgrass/berries/berries.gd")
const _Weather := preload("res://addons/wildgrass/weather/weather.gd")
const _TallGrass := preload("res://addons/wildgrass/life/tall_grass.gd")
const _Footprints := preload("res://addons/wildgrass/life/footprints.gd")
const _Reflections := preload("res://addons/wildgrass/life/reflections.gd")
const _ReflectionsDriver := preload("res://addons/wildgrass/life/reflections_driver.gd")
const _Zones := preload("res://addons/wildgrass/maps/zones.gd")
const _Debug := preload("res://addons/wildgrass/debug/debug.gd")
const _EngineTools := preload("res://addons/wildgrass/debug/engine_tools.gd")
const _Events := preload("res://addons/wildgrass/events/events.gd")
const _Trainer := preload("res://addons/wildgrass/party/trainer.gd")
const _PokemonMaker := preload("res://addons/wildgrass/party/pokemon_maker.gd")
const _Party := preload("res://addons/wildgrass/party/party.gd")
const _ItemEffects := preload("res://addons/wildgrass/party/item_effects.gd")
const _Screen := preload("res://addons/wildgrass/screen/screen.gd")
const _ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")
const _Particles := preload("res://addons/wildgrass/particles/particles.gd")
const _AfterWalkers := preload("res://addons/wildgrass/walking/after_walkers.gd")
const _PlayerLooks := preload("res://addons/wildgrass/walking/player_looks.gd")

## A project setting here names a subclass to use instead of a service.
const SERVICE_SETTING_PREFIX := "wildgrass/services/"
const SCREEN_LAYER := 100

var paths: _Paths
@warning_ignore("shadowed_global_identifier")
var log: _Log
var config: _ConfigRegistry
var display: _Display
var hooks: _Hooks
var clock: _Clock
## Reads every data resource at start (foundation: Data).
var data: _DataLoader
var texts: _Texts
var screens: _ScreenRegistry
var maps: _Maps
var tiles: _Tiles
var walkers: _Walkers
var events: _Events
var followers: _Followers
var story: _Story
var quests: _Quests
var items: _Items
var bag: _Bag
var dialogue: _Dialogue
var save: _Save
var menu: _Menu
var options: _Options
var title: _Title
var species: _SpeciesData
var types: _Types
var moves: _Moves
var abilities: _Abilities
var natures: _Natures
## The player as a trainer.
var trainer: _Trainer
## Makes Pokémon and binds them to the game's data.
var pokemon: _PokemonMaker
## The player's Pokémon.
var party: _Party
## The engine's ways an item works on a Pokémon (feature 8).
var item_effects: _ItemEffects
## What scenes do to the screen: tone, flash, shake, scroll, pictures.
var screen: _Screen
## Particles over characters: emotions (feature 22).
var particles: _Particles
## How the player looks: its sheets (feature 24).
var player_look: _PlayerLooks
var pokedex: _Pokedex
var encounters: _Encounters
## Battles and the moves' procedures (feature 33).
var battles: _Battles
var audio: _Audio
var daytime: _Daytime
## Berry trees (feature 28).
var berries: _Berries
var weather: _Weather
var grass: _TallGrass
var footprints: _Footprints
var reflections: _Reflections
var zones: _Zones
## The debug tools.
var debug: _Debug
## The engine's debug tools, on the `engine` page.
var debug_tools: _EngineTools
## The Studio layer, installed when the project is a Studio project.
var studio: _Studio
## Parent of every open screen, above the game.
var screen_layer: CanvasLayer
## Default parent of the maps on screen; y-sorted, so the lower map draws on top.
var map_host: Node2D


func _init() -> void:
	paths = _service(&"paths", _Paths)
	log = _service(&"log", _Log)
	config = _service(&"config", _ConfigRegistry, [paths, log])
	display = _service(&"display", _Display)
	hooks = _service(&"hooks", _Hooks)
	clock = _service(&"clock", _Clock)
	daytime = _service(&"daytime", _Daytime, [log, config, hooks])
	texts = _service(&"texts", _Texts, [paths, log, config, hooks])
	screen_layer = CanvasLayer.new()
	screen_layer.name = "Screens"
	screen_layer.layer = SCREEN_LAYER
	add_child(screen_layer)
	screens = _service(&"screens", _ScreenRegistry, [log, screen_layer])
	map_host = Node2D.new()
	map_host.name = "Map"
	map_host.y_sort_enabled = true
	add_child(map_host)
	maps = _service(&"maps", _Maps, [paths, log, config, hooks, screens, map_host])
	daytime.follow(maps)
	zones = _service(&"zones", _Zones, [paths, log, maps, screens, texts, screen_layer])
	zones.config = config
	weather = _service(&"weather", _Weather, [paths, log])
	screen = _service(&"screen", _Screen, [log, config])
	add_child(_ScreenView.new(screen))
	maps.traveller_arrived.connect(func(_direction: Vector2i, _point: Node2D) -> void: screen.reset_scroll())
	weather.daytime = daytime
	weather.follow(maps)
	tiles = _service(&"tiles", _Tiles, [log, config, hooks, maps])
	story = _service(&"story", _Story, [log, hooks, maps])
	texts.add_placeholder("flag", story.flag_text)
	texts.add_placeholder("value", story.value_text)
	quests = _service(&"quests", _Quests, [log, hooks, paths])
	items = _service(&"items", _Items, [paths, log, config])
	species = _service(&"species", _SpeciesData, [paths, log])
	types = _service(&"types", _Types, [paths, log])
	moves = _service(&"moves", _Moves, [paths, log])
	abilities = _service(&"abilities", _Abilities, [paths, log])
	natures = _service(&"natures", _Natures, [paths, log])
	battles = _service(&"battles", _Battles, [log, config, types, moves])
	pokedex = _service(&"pokedex", _Pokedex, [paths, log, config, species])
	bag = _service(&"bag", _Bag, [log, hooks, items, quests])
	trainer = _service(&"trainer", _Trainer, [log, texts])
	pokemon = _service(&"pokemon", _PokemonMaker, [log, config, species, natures, moves, bag, trainer, zones])
	party = _service(&"party", _Party, [log, config, pokemon, pokedex, hooks])
	walkers = _service(&"walkers", _Walkers, [log, config, hooks, screens, maps, tiles])
	dialogue = _service(&"dialogue", _Dialogue, [log, config, hooks, screens, maps, texts])
	item_effects = _ItemEffects.new(dialogue, moves, natures, config, bag)
	item_effects.add_to(items)
	item_effects.party = party
	items.pokemon_user = party.use_item
	walkers.dialogue = dialogue
	walkers.story = story
	walkers.bag = bag
	bag.texts = texts
	encounters = _service(&"encounters", _Encounters, [paths, log, config, maps, story, species, tiles, hooks, pokedex, dialogue])
	walkers.encounters = encounters
	events = _service(&"events", _Events, [paths, log, hooks, maps, story, walkers, clock])
	events.bag = bag
	events.items = items
	events.moves = moves
	events.dialogue = dialogue
	events.texts = texts
	events.party = party
	events.pokemon = pokemon
	events.trainer = trainer
	events.species = species
	events.screen = screen
	events.weather = weather
	berries = _service(&"berries", _Berries, [log, config, items, bag, daytime])
	berries.follow(maps, events, dialogue)
	events.berries = berries
	items.add_use(&"watering_can", berries.use_watering_can)
	followers = _service(&"followers", _Followers, [log, hooks, maps, walkers, species])
	followers.watch_party(party)
	events.followers = followers
	particles = _service(&"particles", _Particles, [paths, log, walkers])
	maps.cleared.connect(particles.clear)
	events.particles = particles
	player_look = _service(&"player_look", _PlayerLooks, [maps, trainer])
	events.player_look = player_look
	var after_walkers := _AfterWalkers.new()
	after_walkers.calls = [particles.advance, func(_delta: float) -> void: player_look.advance()]
	add_child(after_walkers)
	grass = _service(&"grass", _TallGrass, [hooks, walkers, tiles])
	footprints = _service(&"footprints", _Footprints, [paths, config, maps, walkers, tiles])
	reflections = _service(&"reflections", _Reflections, [config, walkers, tiles])
	var reflections_driver := _ReflectionsDriver.new()
	reflections_driver.name = "Reflections"
	reflections_driver.reflections = reflections
	add_child(reflections_driver)
	var audio_host := Node.new()
	audio_host.name = "Audio"
	add_child(audio_host)
	audio = _service(&"audio", _Audio, [paths, log, config, species, audio_host])
	events.audio = audio
	particles.audio = audio
	audio.follow(maps)
	story.add_tags(dialogue)
	bag.add_tags(dialogue, screens)
	save = _service(&"save", _Save, [paths, log, config, hooks])
	_add_parts()
	menu = _service(&"menu", _Menu, [log, screens, story])
	menu.services = {"bag": bag, "dialogue": dialogue, "texts": texts, "save": save}
	walkers.menu = menu
	_add_entries()
	options = _service(&"options", _Options, [paths, log, config])
	menu.services["options"] = options
	menu.add_entry(&"options", "wg.menu.options", menu.open_options, "", &"save")
	title = _service(&"title", _Title, [paths, log, config, screens, story, maps, dialogue, save, options, texts])
	title.audio = audio
	audio.follow_game(screens, dialogue, save, bag, items)
	config.register(&"log", WgLogConfig, "log")
	config.register(&"summary", WgSummaryConfig, "summary")
	config.register(&"display", WgDisplayConfig, "display")
	config.register(&"language", WgLanguageConfig, "language")
	config.register(&"bag", WgBagConfig, "bag")
	config.register(&"save", WgSaveConfig, "save")
	config.register(&"options", WgOptionsConfig, "options")
	config.register(&"menu", WgMenuConfig, "menu")
	config.register(&"map", WgMapConfig, "map")
	config.register(&"movement", WgMovementConfig, "movement")
	config.register(&"dialogue", WgDialogueConfig, "dialogue")
	config.register(&"studio", WgStudioConfig, "studio")
	config.register(&"title", WgTitleConfig, "title")
	config.register(&"pokemon", WgPokemonConfig, "pokemon")
	config.register(&"party", WgPartyConfig, "party")
	config.register(&"pokedex", WgPokedexConfig, "pokedex")
	config.register(&"encounters", WgEncountersConfig, "encounters")
	config.register(&"battle", WgBattleConfig, "battle")
	config.register(&"audio", WgAudioConfig, "audio")
	config.register(&"daytime", WgDaytimeConfig, "daytime")
	config.register(&"berries", WgBerriesConfig, "berries")
	config.register(&"footprints", WgFootprintsConfig, "footprints")
	config.register(&"reflections", WgReflectionsConfig, "reflections")
	studio = _service(&"studio", _Studio, [paths, log, config, hooks])
	if studio.is_project():
		studio.install(texts, items, quests, species, types, moves, abilities, natures, pokedex, encounters, zones)
	# Every item, species, move, ability, nature and type read once, while
	# the title shows: no screen reads a list as it opens.
	data = _service(&"data", _DataLoader, [log])
	# The national Pokédex ordered once the species are read: the reference
	# reads its Pokédexes as it starts.
	data.loaded.connect(pokedex.national)
	data.start([items, species.get(&"_catalog"), moves.get(&"_catalog"), abilities.get(&"_catalog"), natures.get(&"_catalog"), types.get(&"_catalog")])
	title.data = data
	menu.services.merge({"pokedex": pokedex, "species": species, "types": types, "screens": screens, "party": party, "items": items, "moves": moves, "audio": audio, "abilities": abilities, "natures": natures, "zones": zones, "maker": pokemon, "config": config})
	menu.add_entry(&"pokedex", "wg.menu.pokedex", _open_pokedex, (config.get_config(&"pokedex") as WgPokedexConfig).condition, &"bag")
	hooks.add(&"story_term", &"wildgrass_party", party.read_term)
	party.screens = screens
	party.story = story
	party.evolutions.daytime = daytime
	daytime.story = story
	encounters.party = party
	encounters.weather = weather
	battles.party = party
	battles.audio = audio
	battles.screens = screens
	battles.maker = pokemon
	battles.trainer = trainer
	battles.maps = maps
	battles.story = story
	battles.bag = bag
	battles.pokedex = pokedex
	battles.events = events
	battles.encounters = encounters
	encounters.start = battles.start_wild
	events.encounters = encounters
	encounters.items = items
	encounters.bag = bag
	items.add_use(&"repel", encounters.use_repel)
	items.add_use(&"event", events.use_item)
	party.evolutions.weather = weather
	party.evolutions.maps = maps
	party.evolutions.story = story
	party.screen_services = menu.services.duplicate()
	party.screen_services.erase("party")
	menu.add_entry(&"pokemon", "wg.menu.pokemon", _open_party, "party:any", &"bag")
	screens.register(&"party", "res://addons/wildgrass/party/party_screen.tscn")
	screens.register(&"summary", "res://addons/wildgrass/party/summary_screen.tscn")
	screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")
	screens.register(&"move_teaching", "res://addons/wildgrass/party/move_teaching_screen.tscn")
	screens.register(&"evolution", "res://addons/wildgrass/party/evolution_screen.tscn")
	screens.register(&"battle", "res://addons/wildgrass/battle/battle_screen.tscn")
	screens.register(&"battle_transition", "res://addons/wildgrass/battle/battle_transition.tscn")
	screens.register(&"transition_none", "res://addons/wildgrass/maps/transitions/none.tscn")
	screens.register(&"transition_fade", "res://addons/wildgrass/maps/transitions/fade.tscn")
	screens.register(&"transition_dissolve", "res://addons/wildgrass/maps/transitions/dissolve.tscn")
	screens.register(&"message_box", "res://addons/wildgrass/dialogue/message_box.tscn")
	screens.register(&"naming", "res://addons/wildgrass/naming/naming_screen.tscn")
	screens.register(&"item_reveal", "res://addons/wildgrass/bag/item_reveal.tscn")
	screens.register(&"bag", "res://addons/wildgrass/bag/bag_screen.tscn")
	screens.register(&"shortcuts", "res://addons/wildgrass/bag/shortcuts_screen.tscn")
	screens.register(&"save", "res://addons/wildgrass/save/save_screen.tscn")
	screens.register(&"save_slots", "res://addons/wildgrass/save/save_slots_screen.tscn")
	screens.register(&"menu", "res://addons/wildgrass/menu/menu_screen.tscn")
	screens.register(&"options", "res://addons/wildgrass/options/options_screen.tscn")
	screens.register(&"splash", "res://addons/wildgrass/title/splash_screen.tscn")
	screens.register(&"title", "res://addons/wildgrass/title/title_screen.tscn")
	screens.register(&"language_choice", "res://addons/wildgrass/title/language_choice_screen.tscn")
	screens.register(&"pokedex", "res://addons/wildgrass/pokedex/pokedex_screen.tscn")
	screens.register(&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn")
	screens.register(&"location_banner", "res://addons/wildgrass/maps/location_banner.tscn")
	screens.register(&"debug", "res://addons/wildgrass/debug/debug_screen.tscn")
	screens.register(&"species_view", "res://addons/wildgrass/debug/species_view_screen.tscn")
	config.register(&"debug", WgDebugConfig, "debug")
	debug = _service(&"debug", _Debug, [log, config, screens])
	debug.services = {"dialogue": dialogue, "texts": texts, "species": species, "screens": screens}
	debug_tools = _EngineTools.new(debug, {
		"texts": texts, "dialogue": dialogue, "bag": bag, "items": items, "quests": quests, "maps": maps,
		"daytime": daytime, "weather": weather, "pokedex": pokedex, "species": species, "clock": clock,
		"encounters": encounters, "followers": followers, "save": save, "hooks": hooks, "screens": screens,
	})


## The engine's parts of a saved game, in the order they are restored.
func _add_parts() -> void:
	save.add_part(&"story", story.state, story.restore, story.reset)
	save.add_part(&"quests", quests.state, quests.restore, quests.reset)
	save.add_part(&"bag", bag.state, bag.restore, bag.reset)
	save.add_part(&"berries", berries.state, berries.restore, berries.reset)
	save.add_part(&"trainer", trainer.state, trainer.restore, trainer.reset)
	save.add_part(&"pokemon", pokemon.state, pokemon.restore, pokemon.reset)
	save.add_part(&"party", party.state, party.restore, party.reset)
	save.add_part(&"clock", clock.state, clock.restore, clock.reset)
	save.add_part(&"daytime", daytime.state, daytime.restore, daytime.reset)
	save.add_part(&"pokedex", pokedex.state, pokedex.restore, pokedex.reset)
	save.add_part(&"encounters", encounters.state, encounters.restore, encounters.reset)
	save.add_part(&"followers", followers.state, followers.restore, followers.reset)
	save.add_part(&"map", walkers.map_state, walkers.restore_map, walkers.reset_map, walkers.check_map)
	save.add_part(&"screen", screen.state, screen.restore, screen.reset)
	save.add_part(&"look", player_look.state, player_look.restore, player_look.reset)
	save.add_part(&"audio", audio.battle_state, audio.restore_battle, audio.reset_battle)
	save.add_part(&"lists", events.lists_state, events.stop_all, events.stop_all)
	hooks.add(&"save_summary", &"wildgrass_clock", clock.save_summary)
	hooks.add(&"save_summary", &"wildgrass_map", walkers.map_summary)
	hooks.add(&"save_summary", &"wildgrass_pokedex", pokedex.save_summary)


## The pause menu's Pokédex entry.
func _open_pokedex() -> bool:
	await menu.show_screen(&"pokedex")
	return false


## The pause menu's Pokémon entry: the party screen; a move used on the map
## closes the menu, then runs its common event, the Pokémon's index in the
## party config's `chosen_value`.
func _open_party() -> bool:
	var opened := await menu.show_screen(&"party", {"mode": &"menu"})
	var shown := opened as WgPartyScreen
	if shown == null or shown.used_move <= 0:
		return false
	story.set_value(StringName(party.config().chosen_value), shown.chosen)
	events.start_common(shown.used_move)
	return true


## The engine's entries of the pause menu, in order.
func _add_entries() -> void:
	menu.add_entry(&"exit", "wg.menu.exit", menu.exit)
	menu.add_entry(&"bag", "wg.menu.bag", menu.open_bag, "!bag_locked")
	menu.add_entry(&"save", "wg.menu.save", menu.open_save, "!save_disabled")


func _ready() -> void:
	paths.asset_missing.connect(func(path: String, requester: String) -> void:
		log.warn(&"paths", "%s, requested by %s" % [path, requester]))
	log.configure(config.get_config(&"log") as WgLogConfig)
	# The display config's, given or by default; a project that chose its
	# window in Godot's settings and gives none keeps that window.
	if config.is_given(&"display") or not display.project_sets_window():
		display.apply(config.get_config(&"display") as WgDisplayConfig, get_window())
	texts.apply_default()
	options.read()
	options.add_engine_options(dialogue, texts)
	audio.setup()
	options.add_volume_options(audio.config().buses)
	_Clock.declare_shader_global()
	clock.updates_shader_global = true
	_Daytime.declare_shader_globals()
	daytime.updates_shader_globals = true
	if debug.is_enabled():
		menu.add_entry(&"debug", "wg.menu.debug", _open_debug, "", &"exit")
	_start.call_deferred()


## The pause menu's Debug entry.
func _open_debug() -> bool:
	return await debug.open_from_menu(menu)


## A traveller out of the tree, back at the title, has no one else to free it:
## it would keep every service alive past the end. The data and the screens'
## scenes still read in Godot's threads are taken back: Godot cannot end with
## a file being read.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if data != null:
		data.stop()
	if screens != null:
		screens.stop()
	if maps != null and is_instance_valid(maps.traveller) and maps.traveller.get_parent() == null:
		maps.traveller.free()


func _process(delta: float) -> void:
	data.advance()
	screens.advance()
	clock.advance(delta)
	events.advance(delta)
	screen.advance(delta)
	daytime.tint_share = screen.day_share
	daytime.advance(delta)
	berries.advance(delta)
	grass.advance(delta)
	footprints.advance(delta)
	reflections.advance(delta)
	audio.advance(delta)
	dialogue.repeat_keys(delta)


func _unhandled_input(event: InputEvent) -> void:
	if screens.handle_input(event):
		get_viewport().set_input_as_handled()


## Runs after every autoload and the main scene are ready, so they can add
## `engine_ready` hooks first.
func _start() -> void:
	menu.keep_cursor = (config.get_config(&"menu") as WgMenuConfig).keep_cursor
	menu.keys = (config.get_config(&"menu") as WgMenuConfig).keys
	hooks.run(&"engine_ready")
	# Every screen's scene read, and each screen prepared, while the title
	# shows: no screen is read as it first opens.
	screens.prepare_all(self)
	ready_for_game.emit()
	if (config.get_config(&"title") as WgTitleConfig).show_at_start:
		title.start()


func _service(service_name: StringName, default: GDScript, args: Array = []) -> Object:
	var script := default
	var path := str(ProjectSettings.get_setting(SERVICE_SETTING_PREFIX + service_name, ""))
	if not path.is_empty():
		var custom := load(path) as GDScript if ResourceLoader.exists(path) else null
		if custom != null and _ConfigRegistry._extends(custom, default):
			script = custom
		else:
			push_error("Wildgrass: %s must be a script extending %s, got '%s'" % [SERVICE_SETTING_PREFIX + service_name, default.resource_path, path])
	return script.callv(&"new", args)
