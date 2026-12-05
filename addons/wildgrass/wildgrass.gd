## Entry point of the engine: every service goes through it.
extends Node

## Emitted once the engine has started and the `engine_ready` hooks have run.
signal ready_for_game

const _Clock := preload("res://addons/wildgrass/core/clock/clock.gd")
const _Daytime := preload("res://addons/wildgrass/daytime/daytime.gd")
const _ReflectionsDriver := preload("res://addons/wildgrass/life/reflections_driver.gd")
const _ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")
const _AfterWalkers := preload("res://addons/wildgrass/walking/after_walkers.gd")

## A project setting here names a subclass to use instead of a service.
const SERVICE_SETTING_PREFIX := WgServices.SETTING_PREFIX
const SCREEN_LAYER := 100

## The engine's services, each with its type (feature 0 bis): every name
## below gives `services.<name>`.
var services := WgServices.new()

var paths: WgPathsService:
	get: return services.paths

@warning_ignore("shadowed_global_identifier")
var log: WgLogService:
	get: return services.log

var config: WgConfigService:
	get: return services.config

var display: WgDisplayService:
	get: return services.display

var hooks: WgHooksService:
	get: return services.hooks

var clock: WgClockService:
	get: return services.clock

var texts: WgTextsService:
	get: return services.texts

var screens: WgScreensService:
	get: return services.screens

var maps: WgMapsService:
	get: return services.maps

var tiles: WgTilesService:
	get: return services.tiles

var walkers: WgWalkersService:
	get: return services.walkers

var events: WgEventsService:
	get: return services.events

var followers: WgFollowersService:
	get: return services.followers

var story: WgStoryService:
	get: return services.story

var quests: WgQuestsService:
	get: return services.quests

var items: WgItemsService:
	get: return services.items

var bag: WgBagService:
	get: return services.bag

var dialogue: WgDialogueService:
	get: return services.dialogue

var save: WgSaveService:
	get: return services.save

var menu: WgMenuService:
	get: return services.menu

var options: WgOptionsService:
	get: return services.options

var title: WgTitleService:
	get: return services.title

var species: WgSpeciesService:
	get: return services.species

var types: WgTypesService:
	get: return services.types

var moves: WgMovesService:
	get: return services.moves

var abilities: WgAbilitiesService:
	get: return services.abilities

var natures: WgNaturesService:
	get: return services.natures

var trainer: WgTrainerService:
	get: return services.trainer

var pokemon: WgPokemonService:
	get: return services.pokemon

var party: WgPartyService:
	get: return services.party

var item_effects: WgItemEffectsService:
	get: return services.item_effects

var screen: WgScreenService:
	get: return services.screen

var particles: WgParticlesService:
	get: return services.particles

var player_look: WgPlayerLookService:
	get: return services.player_look

var pokedex: WgPokedexService:
	get: return services.pokedex

var encounters: WgEncountersService:
	get: return services.encounters

var battles: WgBattlesService:
	get: return services.battles

var audio: WgAudioService:
	get: return services.audio

var daytime: WgDaytimeService:
	get: return services.daytime

var berries: WgBerriesService:
	get: return services.berries

var weather: WgWeatherService:
	get: return services.weather

var grass: WgGrassService:
	get: return services.grass

var footprints: WgFootprintsService:
	get: return services.footprints

var reflections: WgReflectionsService:
	get: return services.reflections

var zones: WgZonesService:
	get: return services.zones

var debug: WgDebugService:
	get: return services.debug

var debug_tools: WgDebugToolsService:
	get: return services.debug_tools

## Reads every data resource at start (foundation: Data).
var data: WgDataService

## The Studio layer, installed when the project is a Studio project.
var studio: WgStudioService
## Parent of every open screen, above the game.
var screen_layer: CanvasLayer
## Default parent of the maps on screen; y-sorted, so the lower map draws on top.
var map_host: Node2D


func _init() -> void:
	screen_layer = CanvasLayer.new()
	screen_layer.name = "Screens"
	screen_layer.layer = SCREEN_LAYER
	add_child(screen_layer)
	services.build(self, screen_layer)
	map_host = maps.host as Node2D
	add_child(_ScreenView.new(screen))
	var after_walkers := _AfterWalkers.new()
	after_walkers.calls = [particles.advance, func(_delta: float) -> void: player_look.advance()]
	add_child(after_walkers)
	var reflections_driver := _ReflectionsDriver.new()
	reflections_driver.name = "Reflections"
	reflections_driver.reflections = reflections
	add_child(reflections_driver)
	studio = services.make(&"studio", WgStudioService, [paths, log, config, hooks])
	if studio.is_project():
		studio.install(texts, items, quests, species, types, moves, abilities, natures, pokedex, encounters, zones)
	# Every item, species, move, ability, nature and type read once, while
	# the title shows: no screen reads a list as it opens.
	data = services.make(&"data", WgDataService, [log])
	# The national Pokédex ordered once the species are read: the reference
	# reads its Pokédexes as it starts.
	data.loaded.connect(pokedex.national)
	data.start([items, species.get(&"_catalog"), moves.get(&"_catalog"), abilities.get(&"_catalog"), natures.get(&"_catalog"), types.get(&"_catalog")])
	title.data = data
	menu.add_entry(&"pokedex", "wg.menu.pokedex", _open_pokedex, (config.get_config(&"pokedex") as WgPokedexConfig).condition, &"bag")
	menu.add_entry(&"pokemon", "wg.menu.pokemon", _open_party, "party:any", &"bag")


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
