## Entry point of the engine: every service goes through it.
extends Node

## Emitted once the engine has started and the `engine_ready` hooks have run.
signal ready_for_game

const _Clock := preload("res://addons/wildgrass/core/clock/clock.gd")
const _Daytime := preload("res://addons/wildgrass/daytime/daytime.gd")
const _ReflectionsDriver := preload("res://addons/wildgrass/life/reflections_driver.gd")
const _ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")
const _LightsView := preload("res://addons/wildgrass/lights/lights_view.gd")
const _OverlaysView := preload("res://addons/wildgrass/overlays/overlays_view.gd")
const _AfterWalkers := preload("res://addons/wildgrass/walking/after_walkers.gd")
const _Modules := preload("res://addons/wildgrass/core/modules/modules.gd")
const _PadDefaults := preload("res://addons/wildgrass/controls/pad_defaults.gd")
const _MenuStyleOption := preload("res://addons/wildgrass/options/menu_style_option.gd")

## A project setting here names a subclass to use instead of a service.
const SERVICE_SETTING_PREFIX := WgServices.SETTING_PREFIX
const SCREEN_LAYER := 100

## The engine's services, each with its type (feature 0 bis): every name
## below gives `services.<name>`.
var services := WgServices.new()

var paths: WgPathsService:
	get:
		return services.paths
	set(_value):
		_refuse_replace(&"paths")

@warning_ignore("shadowed_global_identifier") var log: WgLogService:
	get:
		return services.log
	set(_value):
		_refuse_replace(&"log")

var config: WgConfigService:
	get:
		return services.config
	set(_value):
		_refuse_replace(&"config")

var display: WgDisplayService:
	get:
		return services.display
	set(_value):
		_refuse_replace(&"display")

var hooks: WgHooksService:
	get:
		return services.hooks
	set(_value):
		_refuse_replace(&"hooks")

var clock: WgClockService:
	get:
		return services.clock
	set(_value):
		_refuse_replace(&"clock")

var texts: WgTextsService:
	get:
		return services.texts
	set(_value):
		_refuse_replace(&"texts")

var screens: WgScreensService:
	get:
		return services.screens
	set(_value):
		_refuse_replace(&"screens")

var maps: WgMapsService:
	get:
		return services.maps
	set(_value):
		_refuse_replace(&"maps")

var tiles: WgTilesService:
	get:
		return services.tiles
	set(_value):
		_refuse_replace(&"tiles")

var walkers: WgWalkersService:
	get:
		return services.walkers
	set(_value):
		_refuse_replace(&"walkers")

var events: WgEventsService:
	get:
		return services.events
	set(_value):
		_refuse_replace(&"events")

var followers: WgFollowersService:
	get:
		return services.followers
	set(_value):
		_refuse_replace(&"followers")

var story: WgStoryService:
	get:
		return services.story
	set(_value):
		_refuse_replace(&"story")

var quests: WgQuestsService:
	get:
		return services.quests
	set(_value):
		_refuse_replace(&"quests")

var items: WgItemsService:
	get:
		return services.items
	set(_value):
		_refuse_replace(&"items")

var bag: WgBagService:
	get:
		return services.bag
	set(_value):
		_refuse_replace(&"bag")

var dialogue: WgDialogueService:
	get:
		return services.dialogue
	set(_value):
		_refuse_replace(&"dialogue")

var save: WgSaveService:
	get:
		return services.save
	set(_value):
		_refuse_replace(&"save")

var menu: WgMenuService:
	get:
		return services.menu
	set(_value):
		_refuse_replace(&"menu")

var options: WgOptionsService:
	get:
		return services.options
	set(_value):
		_refuse_replace(&"options")

var controls: WgControlsService:
	get:
		return services.controls
	set(_value):
		_refuse_replace(&"controls")

var title: WgTitleService:
	get:
		return services.title
	set(_value):
		_refuse_replace(&"title")

var species: WgSpeciesService:
	get:
		return services.species
	set(_value):
		_refuse_replace(&"species")

var types: WgTypesService:
	get:
		return services.types
	set(_value):
		_refuse_replace(&"types")

var moves: WgMovesService:
	get:
		return services.moves
	set(_value):
		_refuse_replace(&"moves")

var abilities: WgAbilitiesService:
	get:
		return services.abilities
	set(_value):
		_refuse_replace(&"abilities")

var natures: WgNaturesService:
	get:
		return services.natures
	set(_value):
		_refuse_replace(&"natures")

var ribbons: WgRibbonsService:
	get:
		return services.ribbons
	set(_value):
		_refuse_replace(&"ribbons")

var trainer: WgTrainerService:
	get:
		return services.trainer
	set(_value):
		_refuse_replace(&"trainer")

var pokemon: WgPokemonService:
	get:
		return services.pokemon
	set(_value):
		_refuse_replace(&"pokemon")

var party: WgPartyService:
	get:
		return services.party
	set(_value):
		_refuse_replace(&"party")

## The Pokérus' days going by for the party (feature 29).
var pokerus: WgPokerus:
	get:
		return services.pokerus
	set(_value):
		_refuse_replace(&"pokerus")

## The forms worn for a while going back: Shaymin's by night, Hoopa's
## after its days (feature 8).
var temporary_forms: WgTemporaryForms:
	get:
		return services.temporary_forms
	set(_value):
		_refuse_replace(&"temporary_forms")

var boxes: WgBoxesService:
	get:
		return services.boxes
	set(_value):
		_refuse_replace(&"boxes")

## The items kept at the PC.
var pc: WgPcService:
	get:
		return services.pc
	set(_value):
		_refuse_replace(&"pc")

## The gifts received by a code or a list, each once.
var mystery_gifts: WgMysteryGiftsService:
	get:
		return services.mystery_gifts
	set(_value):
		_refuse_replace(&"mystery_gifts")

var daycare: WgDaycareService:
	get:
		return services.daycare
	set(_value):
		_refuse_replace(&"daycare")

## The Safari Zone's visits (feature 53).
var safari: WgSafariService:
	get:
		return services.safari
	set(_value):
		_refuse_replace(&"safari")

## What each step on the map does to the party: poison, friendship.
var field_steps: WgFieldSteps:
	get:
		return services.field_steps
	set(_value):
		_refuse_replace(&"field_steps")

var item_effects: WgItemEffectsService:
	get:
		return services.item_effects
	set(_value):
		_refuse_replace(&"item_effects")

var screen: WgScreenService:
	get:
		return services.screen
	set(_value):
		_refuse_replace(&"screen")

var particles: WgParticlesService:
	get:
		return services.particles
	set(_value):
		_refuse_replace(&"particles")

var player_look: WgPlayerLookService:
	get:
		return services.player_look
	set(_value):
		_refuse_replace(&"player_look")

var protagonists: WgProtagonistsService:
	get:
		return services.protagonists
	set(_value):
		_refuse_replace(&"protagonists")

var pokedex: WgPokedexService:
	get:
		return services.pokedex
	set(_value):
		_refuse_replace(&"pokedex")

var encounters: WgEncountersService:
	get:
		return services.encounters
	set(_value):
		_refuse_replace(&"encounters")

## The honey trees (feature 42).
var honey_trees: WgHoneyTrees:
	get:
		return services.honey_trees
	set(_value):
		_refuse_replace(&"honey_trees")

var battles: WgBattlesService:
	get:
		return services.battles
	set(_value):
		_refuse_replace(&"battles")

var nuzlocke: WgNuzlockeService:
	get:
		return services.nuzlocke
	set(_value):
		_refuse_replace(&"nuzlocke")

var mining: WgMiningService:
	get:
		return services.mining
	set(_value):
		_refuse_replace(&"mining")

var hall_of_fame: WgHallOfFameService:
	get:
		return services.hall_of_fame
	set(_value):
		_refuse_replace(&"hall_of_fame")

var audio: WgAudioService:
	get:
		return services.audio
	set(_value):
		_refuse_replace(&"audio")

var daytime: WgDaytimeService:
	get:
		return services.daytime
	set(_value):
		_refuse_replace(&"daytime")

var berries: WgBerriesService:
	get:
		return services.berries
	set(_value):
		_refuse_replace(&"berries")

var shops: WgShopsService:
	get:
		return services.shops
	set(_value):
		_refuse_replace(&"shops")

var weather: WgWeatherService:
	get:
		return services.weather
	set(_value):
		_refuse_replace(&"weather")

## The dark of a map and the lights on its characters (feature 40).
var lights: WgLightsService:
	get:
		return services.lights
	set(_value):
		_refuse_replace(&"lights")

## Full-screen effects over the map and the map's fog (feature 48).
var overlays: WgOverlaysService:
	get:
		return services.overlays
	set(_value):
		_refuse_replace(&"overlays")

var reflections: WgReflectionsService:
	get:
		return services.reflections
	set(_value):
		_refuse_replace(&"reflections")

var ride: WgRideService:
	get:
		return services.ride
	set(_value):
		_refuse_replace(&"ride")

var zones: WgZonesService:
	get:
		return services.zones
	set(_value):
		_refuse_replace(&"zones")

var debug: WgDebugService:
	get:
		return services.debug
	set(_value):
		_refuse_replace(&"debug")

var debug_tools: WgDebugToolsService:
	get:
		return services.debug_tools
	set(_value):
		_refuse_replace(&"debug_tools")

## Reads every data resource at start (foundation: Data).
var data: WgDataService

## The import modules found (`WgImportModule`), each started with the
## services: the Studio layer's is one. `module(id)` finds one.
var modules: Array[WgImportModule] = []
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
	add_child(_LightsView.new(lights))
	add_child(_OverlaysView.new(overlays, maps))
	var after_walkers := _AfterWalkers.new()
	after_walkers.calls = [
		particles.advance,
		func(_delta: float) -> void: player_look.advance(),
		lights.advance,
		overlays.advance,
	]
	add_child(after_walkers)
	var reflections_driver := _ReflectionsDriver.new()
	reflections_driver.name = "Reflections"
	reflections_driver.reflections = reflections
	add_child(reflections_driver)
	# The engine's joypad buttons before an import module's keys: theirs
	# come on top (feature 44).
	_PadDefaults.install((config.get_config(&"controls") as WgControlsConfig).joypad)
	modules = _Modules.find()
	for module in modules:
		module.start(services)
	# Every item, species, move, ability, nature, ribbon and type read once, while
	# the title shows: no screen reads a list as it opens.
	data = services.make(&"data", WgDataService, [log])
	# The national Pokédex ordered once the species are read: the reference
	# reads its Pokédexes as it starts.
	data.loaded.connect(pokedex.national)
	data.start(
		[
			items,
			species._catalog,
			moves._catalog,
			abilities._catalog,
			natures._catalog,
			ribbons._catalog,
			types._catalog,
			battles.trainers._catalog
		]
	)
	title.data = data
	# The icons of the party and of the boxes about to show: read in
	# a thread before they show.
	party.fetch = data.fetch
	boxes.fetch = data.fetch
	menu.add_entry(
		&"pokedex",
		"wg.menu.pokedex",
		_open_pokedex,
		(config.get_config(&"pokedex") as WgPokedexConfig).condition,
		&"bag"
	)
	menu.add_entry(&"pokemon", "wg.menu.pokemon", _open_party, "party:any", &"bag")
	menu.add_entry(
		&"trainer_card",
		"wg.menu.trainer_card",
		_open_trainer_card,
		trainer.config().card_condition,
		&"options"
	)


## The import module of id `id` (`&"studio"`…), null if there is none.
func module(id: StringName) -> WgImportModule:
	for found in modules:
		if found.id == id:
			return found
	return null


## A service is chosen once, as the engine is built: a game names its own
## subclass in the project setting. Assigning one later would link it to no
## other service, so it is refused, said, and the engine's kept.
func _refuse_replace(service_name: StringName) -> void:
	log.error(
		&"engine",
		(
			(
				"Wildgrass.%s cannot be replaced once the engine is built: "
				+ "name a subclass in the project setting %s%s"
			)
			% [service_name, SERVICE_SETTING_PREFIX, service_name]
		)
	)


## The pause menu's Pokédex entry.
func _open_pokedex() -> bool:
	await menu.show_screen(&"pokedex")
	return false


## The pause menu's trainer card entry.
func _open_trainer_card() -> bool:
	await menu.show_screen(&"trainer_card")
	return false


## The pause menu's Pokémon entry: the party screen; a move used on the map
## closes the menu, then runs its common event, or its work of the engine's
## (feature 42), the Pokémon's index in the party config's `chosen_value`.
func _open_party() -> bool:
	var opened := await menu.show_screen(&"party", {"mode": &"menu"})
	var shown := opened as WgPartyScreen
	if shown == null or shown.used_move <= 0 and not shown.used_call.is_valid():
		return false
	story.set_value(StringName(party.config().chosen_value), shown.chosen)
	if shown.used_call.is_valid():
		events.commons.start_call(shown.used_call)
	else:
		events.start_common(shown.used_move)
	return true


func _ready() -> void:
	paths.asset_missing.connect(
		func(path: String, requester: String) -> void:
			log.warn(&"paths", "%s, requested by %s" % [path, requester])
	)
	log.configure(config.get_config(&"log") as WgLogConfig)
	services.warn_unused_settings()
	# The display config's, given or by default; a project that chose its
	# window in Godot's settings and gives none keeps that window.
	if config.is_given(&"display") or not display.project_sets_window():
		display.apply(config.get_config(&"display") as WgDisplayConfig, get_window())
	display.show_pointer(config.get_config(&"display") as WgDisplayConfig, get_tree().root)
	texts.apply_default()
	options.add_engine_options(dialogue, texts)
	audio.setup()
	options.add_volume_options(audio.config().buses)
	options.add_run_option(walkers)
	options.add_battle_style_option(battles)
	_MenuStyleOption.add(options, screens)
	options.add_autosave_option(save.config().autosave)
	# The game's, the engine's and an import module's keys are in: the
	# player's come on top, and the options get the controls' entry.
	controls.start()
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
## scenes are read no more, the file being read waited for, a quiet save under
## way finished, a mystery gift asked for given up: Godot cannot end with a
## file being read or written.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if data != null:
		data.stop()
	if save != null:
		save.finish_writing()
	if mystery_gifts != null:
		mystery_gifts.cancel()
	if screens != null:
		screens.stop()
	if maps != null and is_instance_valid(maps.traveller) and maps.traveller.get_parent() == null:
		maps.traveller.free()


func _process(delta: float) -> void:
	data.advance()
	boxes.advance()
	screens.advance(delta)
	clock.advance(delta)
	events.advance(delta)
	save.advance()
	services.autosave.advance()
	screen.advance(delta)
	daytime.tint_share = screen.day_share
	daytime.advance(delta)
	screen.day_tone = daytime.map_tone()
	berries.advance(delta)
	ride.advance(delta)
	reflections.advance(delta)
	audio.advance(delta)
	dialogue.repeat_keys(delta)


## The pointer's right button and wheel, before Godot's controls under it
## (a list would scroll): the top screen's keys if it takes them.
func _input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton
		and screens.handle_pointer_key(event, dialogue.config().actions)
	):
		get_viewport().set_input_as_handled()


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
	screens.prepare_all()
	ready_for_game.emit()
	if (config.get_config(&"title") as WgTitleConfig).show_at_start:
		title.start()
