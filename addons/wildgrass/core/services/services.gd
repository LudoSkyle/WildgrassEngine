## The engine's services, together, each with its type (feature 0 bis).
## `build()` makes every one in order and links them: the order and the
## links are written here only. The autoload holds one (`Wildgrass.party`
## is `services.party`); the tests' world holds one too.
##
## A service already set before `build()` is kept (the tests give their own
## paths and log). Each one is replaceable by a subclass: project setting
## `wildgrass/services/<name>` (feature 0).
class_name WgServices
extends RefCounted

## A project setting here names a subclass to use instead of a service.
const SETTING_PREFIX := "wildgrass/services/"

const _QuestInformer := preload("res://addons/wildgrass/story/quest_informer.gd")
const _PokeRadarView := preload("res://addons/wildgrass/wild/poke_radar_view.gd")
const _GiftReader := preload("res://addons/wildgrass/mystery_gift/gift_reader.gd")

var paths: WgPathsService
@warning_ignore("shadowed_global_identifier") var log: WgLogService
var config: WgConfigService
var display: WgDisplayService
var hooks: WgHooksService
var clock: WgClockService
var texts: WgTextsService
var screens: WgScreensService
var maps: WgMapsService
var tiles: WgTilesService
var walkers: WgWalkersService
var events: WgEventsService
var followers: WgFollowersService
var story: WgStoryService
var quests: WgQuestsService
var items: WgItemsService
var bag: WgBagService
## The items kept at the PC.
var pc: WgPcService
## The gifts received by a code or a list, each once.
var mystery_gifts: WgMysteryGiftsService
var dialogue: WgDialogueService
var save: WgSaveService
var menu: WgMenuService
var options: WgOptionsService
var controls: WgControlsService
var title: WgTitleService
var species: WgSpeciesService
var types: WgTypesService
var moves: WgMovesService
var abilities: WgAbilitiesService
var natures: WgNaturesService
## The ribbons a Pokémon may wear (feature 26).
var ribbons: WgRibbonsService
## The player as a trainer.
var trainer: WgTrainerService
## Makes Pokémon and binds them to the game's data.
var pokemon: WgPokemonService
## The player's Pokémon.
var party: WgPartyService
## The Pokérus' days going by for the party (feature 29).
var pokerus: WgPokerus
var temporary_forms: WgTemporaryForms
## The moves the party screen uses by the engine's own work (feature 42).
var field_moves: WgFieldMoves
## Where the Pokémon go when the party is full (feature 33).
var boxes: WgBoxesService
## The day care: Pokémon left to grow and breed.
var daycare: WgDaycareService
var safari: WgSafariService
## What each step on the map does to the party: poison, friendship.
var field_steps: WgFieldSteps
## The engine's ways an item works on a Pokémon (feature 8).
var item_effects: WgItemEffectsService
## What scenes do to the screen: tone, flash, shake, scroll, pictures.
var screen: WgScreenService
## Particles over characters: emotions (feature 22).
var particles: WgParticlesService
## The dark of a map and the lights on its characters (feature 40).
var lights: WgLightsService
## Full-screen effects over the map and the map's fog (feature 48).
var overlays: WgOverlaysService
## How the player looks: its sheets (feature 24).
var player_look: WgPlayerLookService
## The protagonists played in turn, each keeping their own parts (feature 50).
var protagonists: WgProtagonistsService
var pokedex: WgPokedexService
var encounters: WgEncountersService
## The honey trees (feature 42).
var honey_trees: WgHoneyTrees
## Battles and the moves' procedures (feature 33).
var battles: WgBattlesService
var nuzlocke: WgNuzlockeService
## The mining game, its record.
var mining: WgMiningService
## The victories registered and their scene (feature 49).
var hall_of_fame: WgHallOfFameService
var audio: WgAudioService
var daytime: WgDaytimeService
## Berry trees (feature 28).
var berries: WgBerriesService
## Shops (feature 34).
var shops: WgShopsService
var weather: WgWeatherService
## The player's ride: on foot, surfing, on a bike (feature 36).
var ride: WgRideService
var reflections: WgReflectionsService
var zones: WgZonesService
## Tells over the map each quest started, finished or failed (feature 7).
var quest_informer: _QuestInformer
## What is seen, heard and said of the Poké Radar.
var radar_view: _PokeRadarView
## Saves the game at each change of map, when the game and the player want it.
var autosave: WgAutosave
## The debug tools.
var debug: WgDebugService
## The engine's debug tools, on the `engine` page.
var debug_tools: WgDebugToolsService
## The names of the services made (`make()`): those a setting can replace.
var _made: Array[StringName] = []


## Makes every service not set yet and links them. `parent` gets the nodes
## the services need (the maps' host, the audio's players); the screens
## open in `screen_layer`.
func build(parent: Node, screen_layer: Node) -> void:
	if paths == null:
		paths = make(&"paths", WgPathsService)
	if log == null:
		log = make(&"log", WgLogService)
	config = make(&"config", WgConfigService, [paths, log])
	_register_configs()
	display = make(&"display", WgDisplayService)
	hooks = make(&"hooks", WgHooksService)
	clock = make(&"clock", WgClockService)
	daytime = make(&"daytime", WgDaytimeService, [log, config, hooks])
	texts = make(&"texts", WgTextsService, [paths, log, config, hooks])
	screens = make(&"screens", WgScreensService, [log, screen_layer])
	screens.services = self
	_register_screens()
	var map_host := Node2D.new()
	map_host.name = "Map"
	map_host.y_sort_enabled = true
	parent.add_child(map_host)
	screens.watch_end(parent)
	maps = make(&"maps", WgMapsService, [paths, log, config, hooks, screens, map_host])
	daytime.follow(maps)
	zones = make(&"zones", WgZonesService, [paths, log, maps, screens, texts, screen_layer])
	zones.config = config
	weather = make(&"weather", WgWeatherService, [paths, log, config])
	screen = make(&"screen", WgScreenService, [log, config])
	# A local: a lambda reaching a field would hold this object, and with it
	# every service, as long as the maps live.
	var scrolled := screen
	# Held weakly: the day holds the maps, which would hold it back.
	var day: WeakRef = weakref(daytime)
	# A scene's tone goes at once, as the reference redraws the map with the
	# day's while the day and night are on.
	maps.traveller_arrived.connect(
		func(_direction: Vector2i, _point: Node2D) -> void:
			scrolled.reset_scroll()
			var shown := day.get_ref() as WgDaytimeService
			if shown != null and shown.is_on():
				scrolled.tone_to(Vector4.ZERO)
	)
	weather.daytime = daytime
	weather.zones = zones
	weather.follow(maps)
	tiles = make(&"tiles", WgTilesService, [log, config, hooks, maps])
	story = make(&"story", WgStoryService, [log, hooks, maps])
	texts.add_placeholder("flag", story.flag_text)
	texts.add_placeholder("value", story.value_text)
	quests = make(&"quests", WgQuestsService, [log, hooks, paths])
	items = make(&"items", WgItemsService, [paths, log, config])
	species = make(&"species", WgSpeciesService, [paths, log])
	types = make(&"types", WgTypesService, [paths, log])
	moves = make(&"moves", WgMovesService, [paths, log])
	abilities = make(&"abilities", WgAbilitiesService, [paths, log])
	natures = make(&"natures", WgNaturesService, [paths, log])
	ribbons = make(&"ribbons", WgRibbonsService, [paths, log])
	battles = make(&"battles", WgBattlesService, [log, config, types, moves, paths])
	nuzlocke = make(&"nuzlocke", WgNuzlockeService, [log, config])
	mining = make(&"mining", WgMiningService, [log, config])
	pokedex = make(&"pokedex", WgPokedexService, [paths, log, config, species])
	bag = make(&"bag", WgBagService, [log, hooks, items, quests])
	pc = make(&"pc", WgPcService, [log, config, hooks, items, bag])
	trainer = make(&"trainer", WgTrainerService, [log, texts, config, hooks])
	pokemon = make(
		&"pokemon", WgPokemonService, [log, config, species, natures, moves, bag, trainer, zones]
	)
	party = make(&"party", WgPartyService, [log, config, pokemon, pokedex, hooks])
	boxes = make(&"boxes", WgBoxesService, [log, config, pokemon])
	party.boxes = boxes
	mystery_gifts = make(
		&"mystery_gifts",
		WgMysteryGiftsService,
		[
			log,
			config,
			hooks,
			_GiftReader.new(log, items, species, moves, abilities, natures, pokemon),
			bag,
			party,
			pokemon,
			parent
		]
	)
	pokerus = WgPokerus.new(party, daytime)
	daytime.clock_minute_changed.connect(pokerus.tell_minute)
	temporary_forms = WgTemporaryForms.new(party, daytime)
	daytime.clock_minute_changed.connect(temporary_forms.tell_minute)
	daycare = make(&"daycare", WgDaycareService, [log, pokemon, bag])
	hall_of_fame = make(&"hall_of_fame", WgHallOfFameService, [log, party, clock, trainer])
	hall_of_fame.maker = pokemon
	walkers = make(&"walkers", WgWalkersService, [log, config, hooks, screens, maps, tiles])
	walkers.traveller_stepped.connect(daycare.step)
	safari = make(&"safari", WgSafariService, [log, config, hooks, bag, maps])
	walkers.traveller_stepped.connect(party.egg_step)
	field_steps = WgFieldSteps.new(party, config)
	field_steps.nuzlocke = nuzlocke
	field_steps.screen = screen
	walkers.traveller_stepped.connect(field_steps.step)
	walkers.field_steps = field_steps
	walkers.party = party
	# Before the message box, which a map changing closes: what the box then ends
	# must find the PC left already.
	pc.menu.follow(maps, story)
	dialogue = make(&"dialogue", WgDialogueService, [log, config, hooks, screens, maps, texts])
	item_effects = WgItemEffectsService.new(dialogue, moves, natures, config, bag)
	item_effects.add_to(items)
	item_effects.party = party
	item_effects.abilities = abilities
	item_effects.daytime = daytime
	items.pokemon_user = party.use_item
	walkers.dialogue = dialogue
	walkers.story = story
	maps.story = story
	walkers.bag = bag
	bag.texts = texts
	bag.story = story
	encounters = make(
		&"encounters",
		WgEncountersService,
		[paths, log, config, maps, story, species, tiles, hooks, pokedex, dialogue]
	)
	walkers.encounters = encounters
	encounters.radar.walkers = walkers
	walkers.traveller_stepped.connect(encounters.radar.step)
	walkers.walker_moved.connect(encounters.radar.follow_walker)
	pokemon.where = encounters.player_place
	zones.encounters = encounters
	events = make(&"events", WgEventsService, [paths, log, hooks, maps, story, walkers, clock])
	honey_trees = WgHoneyTrees.new(log, config)
	honey_trees.trainer = trainer
	events.honey_trees = honey_trees
	events.bag = bag
	events.pc = pc
	events.mystery_gifts = mystery_gifts
	mystery_gifts.screens = screens
	pc.menu.screens = screens
	pc.menu.dialogue = dialogue
	events.items = items
	events.moves = moves
	events.dialogue = dialogue
	events.texts = texts
	events.party = party
	events.daycare = daycare
	events.quests = quests
	events.pokedex = pokedex
	events.zones = zones
	events.values.layer = screen_layer
	events.pokemon = pokemon
	events.trainer = trainer
	events.species = species
	events.screen = screen
	events.weather = weather
	events.daytime = daytime
	berries = make(&"berries", WgBerriesService, [log, config, items, bag, daytime])
	berries.follow(maps, events, dialogue)
	events.berries = berries
	items.add_use(&"watering_can", berries.use_watering_can)
	shops = make(&"shops", WgShopsService, [log, config, items, bag, screens, species])
	events.shops = shops
	followers = make(&"followers", WgFollowersService, [log, hooks, maps, walkers, species])
	followers.watch_party(party)
	walkers.traveller_stepped.connect(followers.step)
	events.followers = followers
	particles = make(&"particles", WgParticlesService, [paths, log, walkers, hooks, config])
	particles.story = story
	maps.cleared.connect(particles.clear)
	events.particles = particles
	lights = make(&"lights", WgLightsService, [log, paths, config, maps, followers, events])
	maps.cleared.connect(lights.reset)
	events.lights = lights
	lights.story = story
	overlays = make(&"overlays", WgOverlaysService, [log, paths, config, maps])
	maps.cleared.connect(overlays.reset)
	events.overlays = overlays
	player_look = make(&"player_look", WgPlayerLookService, [maps, trainer])
	events.player_look = player_look
	protagonists = make(
		&"protagonists",
		WgProtagonistsService,
		[log, story, bag, party, trainer, player_look, pokedex]
	)
	events.protagonists = protagonists
	ride = make(&"ride", WgRideService, [log, config, hooks, maps, tiles, walkers])
	ride.start_common = events.start_common
	ride.story = story
	events.ride = ride
	events.mining = mining
	ride.changed.connect(followers.put_back.unbind(1))
	encounters.radar.ride = ride
	ride.changed.connect(encounters.radar.follow_ride)
	player_look.ride = ride
	hooks.add(&"step_pace", &"wildgrass_player_look", player_look.held_pace, 1)
	reflections = make(&"reflections", WgReflectionsService, [config, walkers, tiles])
	reflections.story = story
	var audio_host := Node.new()
	audio_host.name = "Audio"
	parent.add_child(audio_host)
	audio = make(&"audio", WgAudioService, [paths, log, config, species, audio_host])
	events.audio = audio
	particles.audio = audio
	pc.menu.audio = audio
	audio.follow(maps)
	ride.audio = audio
	story.add_tags(dialogue)
	bag.add_tags(dialogue, screens)
	save = make(&"save", WgSaveService, [paths, log, config, hooks])
	_add_parts()
	menu = make(&"menu", WgMenuService, [log, screens, story])
	menu.bag = bag
	walkers.menu = menu
	options = make(&"options", WgOptionsService, [paths, log, config])
	controls = make(&"controls", WgControlsService, [log, config, options])
	autosave = WgAutosave.new(save, maps, events, screens, story, options)
	mystery_gifts.autosave = autosave
	_add_entries()
	title = make(
		&"title",
		WgTitleService,
		[paths, log, config, screens, story, maps, dialogue, save, options, texts]
	)
	title.audio = audio
	events.title = title
	events.save = save
	# Before a game's own handlers: a new game may shut the menu itself.
	hooks.add(&"new_game", &"wildgrass_menu", menu.unlock.unbind(1))
	hooks.add(&"game_loaded", &"wildgrass_menu", menu.unlock.unbind(1))
	title.back_to_title.connect(menu.unlock)
	audio.follow_game(screens, dialogue, save, bag, items)
	hooks.add(&"story_term", &"wildgrass_party", party.read_term)
	party.screens = screens
	party.story = story
	boxes.story = story
	boxes.texts = texts
	boxes.pokedex = pokedex
	party.evolutions.daytime = daytime
	daytime.story = story
	weather.story = story
	encounters.party = party
	encounters.roaming.maker = pokemon
	hooks.add(WgRoaming.MOVE_HOOK, &"wildgrass_roaming", encounters.roaming.move_as_the_reference)
	encounters.weather = weather
	battles.party = party
	battles.audio = audio
	battles.screens = screens
	battles.maker = pokemon
	battles.player = trainer
	battles.maps = maps
	maps.covered.connect(battles.forget_background)
	battles.story = story
	battles.bag = bag
	battles.pokedex = pokedex
	battles.events = events
	# The map stands still while a battle is played or a screen of its own
	# is open, as the reference's scenes.
	events.paused = is_map_still
	screen.paused = is_map_still
	lights.paused = is_map_still
	overlays.paused = is_map_still
	overlays.audio = audio
	overlays.screen = screen
	walkers.in_battle = battles.is_playing
	battles.encounters = encounters
	battles.quests = quests
	battles.abilities = abilities
	battles.hooks = hooks
	party.quests = quests
	quests.add_earning(&"pokemon", party.give_pokemon, party.can_give)
	quests.add_earning(&"egg", party.give_egg, party.can_give)
	quest_informer = _QuestInformer.new(log, quests, maps, screens, texts, screen_layer)
	quest_informer.config = config
	quest_informer.audio = audio
	quest_informer.dialogue = dialogue
	quest_informer.zones = zones
	battles.weather = weather
	battles.nuzlocke = nuzlocke
	nuzlocke.story = story
	nuzlocke.party = party
	nuzlocke.bag = bag
	nuzlocke.pokedex = pokedex
	nuzlocke.maker = pokemon
	nuzlocke.follow(maps, zones)
	field_steps.story = story
	field_steps.dialogue = dialogue
	field_steps.audio = audio
	field_steps.battles = battles
	mining.screens = screens
	mining.audio = audio
	hall_of_fame.screens = screens
	encounters.start = battles.start_wild
	safari.dialogue = dialogue
	safari.story = story
	safari.events = events
	walkers.traveller_stepped.connect(safari.step)
	walkers.safari = safari
	battles.safari = safari
	events.safari = safari
	encounters.allied = battles.wild_allies
	events.encounters = encounters
	events.battles = battles
	encounters.items = items
	encounters.bag = bag
	items.add_use(&"repel", encounters.use_repel)
	items.add_use(&"event", events.commons.use_item)
	party.evolutions.weather = weather
	party.evolutions.maps = maps
	party.evolutions.story = story
	party.evolutions.tiles = tiles
	party.dialogue = dialogue
	party.audio = audio
	party.texts = texts
	party.bag = bag
	texts.add_placeholder("party", party.name_text)
	daycare.texts = texts
	daycare.story = story
	texts.add_placeholder("daycare", daycare.name_text)
	field_moves = WgFieldMoves.new()
	field_moves.party = party
	field_moves.dialogue = dialogue
	field_moves.encounters = encounters
	field_moves.weather = weather
	field_moves.maps = maps
	field_moves.screens = screens
	field_moves.moves = moves
	field_moves.story = story
	field_moves.events = events
	field_moves.config = config
	field_moves.ride = ride
	party.field_moves = field_moves
	items.add_use(&"honey", field_moves.use_honey)
	radar_view = _PokeRadarView.new(encounters.radar)
	radar_view.dialogue = dialogue
	radar_view.events = events
	radar_view.particles = particles
	radar_view.audio = audio
	radar_view.texts = texts
	radar_view.screens = screens
	radar_view.tiles = tiles
	radar_view.config = config
	radar_view.layer = events.values.layer
	items.add_use(&"poke_radar", radar_view.use_item)
	debug = make(&"debug", WgDebugService, [log, config, screens])
	debug_tools = WgDebugToolsService.new(debug, self)


## Service `service_name`: the project's subclass if its setting names one
## that extends `default`, else `default`; made with `args`.
## True while the map stands still: a battle played, or a screen open that
## stills it (`WgScreen.stills_map`), as the reference's scenes.
func is_map_still() -> bool:
	return battles.is_playing() or screens.stills_map()


func make(service_name: StringName, default: GDScript, args: Array = []) -> Object:
	_made.append(service_name)
	var script := default
	var path := str(ProjectSettings.get_setting(SETTING_PREFIX + service_name, ""))
	if not path.is_empty():
		var custom := load(path) as GDScript if ResourceLoader.exists(path) else null
		if custom != null and WgConfigService._extends(custom, default):
			script = custom
		else:
			push_error(
				(
					"Wildgrass: %s must be a script extending %s, got '%s'"
					% [SETTING_PREFIX + service_name, default.resource_path, path]
				)
			)
	return script.callv(&"new", args)


## Warns of each `wildgrass/services/<name>` setting that replaces nothing:
## no service is made under that name (misspelled, or not replaceable). For
## the engine, once its modules have started: they make services too.
func warn_unused_settings() -> void:
	for property: Dictionary in ProjectSettings.get_property_list():
		var setting := str(property["name"])
		if (
			setting.begins_with(SETTING_PREFIX)
			and not StringName(setting.trim_prefix(SETTING_PREFIX)) in _made
			and not str(ProjectSettings.get_setting(setting)).is_empty()
		):
			log.warn(
				&"engine",
				(
					"project setting %s replaces nothing: no replaceable service has that name"
					% setting
				)
			)


func _register_configs() -> void:
	config.register(&"rules", WgRulesConfig, "rules")
	config.register(&"log", WgLogConfig, "log")
	config.register(&"summary", WgSummaryConfig, "summary")
	config.register(&"display", WgDisplayConfig, "display")
	config.register(&"language", WgLanguageConfig, "language")
	config.register(&"bag", WgBagConfig, "bag")
	config.register(&"save", WgSaveConfig, "save")
	config.register(&"options", WgOptionsConfig, "options")
	config.register(&"controls", WgControlsConfig, "controls")
	config.register(&"menu", WgMenuConfig, "menu")
	config.register(&"map", WgMapConfig, "map")
	config.register(&"movement", WgMovementConfig, "movement")
	config.register(&"dialogue", WgDialogueConfig, "dialogue")
	config.register(&"title", WgTitleConfig, "title")
	config.register(&"credits", WgCreditsConfig, "credits")
	config.register(&"pokemon", WgPokemonConfig, "pokemon")
	config.register(&"party", WgPartyConfig, "party")
	config.register(&"boxes", WgBoxesConfig, "boxes")
	config.register(&"pc", WgPcConfig, "pc")
	config.register(&"mystery_gifts", WgMysteryGiftsConfig, "mystery_gifts")
	config.register(&"quest_banner", WgQuestBannerConfig, "quest_banner")
	config.register(&"pokedex", WgPokedexConfig, "pokedex")
	config.register(&"trainer", WgTrainerConfig, "trainer")
	config.register(&"encounters", WgEncountersConfig, "encounters")
	config.register(&"battle", WgBattleConfig, "battle")
	config.register(&"battle_animations", WgBattleAnimationsConfig, "battle_animations")
	config.register(&"safari", WgSafariConfig, "safari")
	config.register(&"nuzlocke", WgNuzlockeConfig, "nuzlocke")
	config.register(&"mining", WgMiningConfig, "mining")
	config.register(&"audio", WgAudioConfig, "audio")
	config.register(&"daytime", WgDaytimeConfig, "daytime")
	config.register(&"weather", WgWeatherConfig, "weather")
	config.register(&"berries", WgBerriesConfig, "berries")
	config.register(&"shops", WgShopsConfig, "shops")
	config.register(&"ride", WgRideConfig, "ride")
	config.register(&"reflections", WgReflectionsConfig, "reflections")
	config.register(&"particles", WgParticlesConfig, "particles")
	config.register(&"lights", WgLightsConfig, "lights")
	config.register(&"overlays", WgOverlaysConfig, "overlays")
	config.register(&"debug", WgDebugConfig, "debug")


func _register_screens() -> void:
	screens.register(&"party", "res://addons/wildgrass/party/party_screen.tscn")
	screens.register(&"summary", "res://addons/wildgrass/party/summary_screen.tscn")
	screens.register(&"level_up", "res://addons/wildgrass/party/level_up_screen.tscn")
	screens.register(&"move_teaching", "res://addons/wildgrass/party/move_teaching_screen.tscn")
	screens.register(&"move_reminder", "res://addons/wildgrass/party/move_reminder_screen.tscn")
	screens.register(&"evolution", "res://addons/wildgrass/party/evolution_screen.tscn")
	screens.register(&"hatching", "res://addons/wildgrass/party/hatching_screen.tscn")
	screens.register(&"field_move", "res://addons/wildgrass/party/field_move_screen.tscn")
	screens.register(&"graveyard", "res://addons/wildgrass/battle/graveyard_screen.tscn")
	screens.register(
		&"hall_of_fame", "res://addons/wildgrass/hall_of_fame/hall_of_fame_screen.tscn"
	)
	screens.register(&"boxes", "res://addons/wildgrass/party/boxes_screen.tscn")
	screens.register(&"battle", "res://addons/wildgrass/battle/battle_screen.tscn")
	for part: String in ["", "_online", "_received", "_opening"]:
		screens.register(
			StringName("mystery_gift" + part),
			"res://addons/wildgrass/mystery_gift/mystery_gift%s_screen.tscn" % part
		)
	screens.register(&"battle_transition", "res://addons/wildgrass/battle/battle_transition.tscn")
	screens.register(&"transition_none", "res://addons/wildgrass/maps/transitions/none.tscn")
	screens.register(&"transition_fade", "res://addons/wildgrass/maps/transitions/fade.tscn")
	screens.register(
		&"transition_dissolve", "res://addons/wildgrass/maps/transitions/dissolve.tscn"
	)
	for teleport: String in ["circle", "sweep", "zoom"]:
		screens.register(
			StringName("transition_" + teleport),
			"res://addons/wildgrass/maps/transitions/%s.tscn" % teleport
		)
	screens.register(&"message_box", "res://addons/wildgrass/dialogue/message_box.tscn")
	screens.register(&"naming", "res://addons/wildgrass/naming/naming_screen.tscn")
	screens.register(&"item_reveal", "res://addons/wildgrass/bag/item_reveal.tscn")
	screens.register(&"bag", "res://addons/wildgrass/bag/bag_screen.tscn")
	screens.register(&"shortcuts", "res://addons/wildgrass/bag/shortcuts_screen.tscn")
	screens.register(&"shop", "res://addons/wildgrass/shops/shop_screen.tscn")
	screens.register(&"save", "res://addons/wildgrass/save/save_screen.tscn")
	screens.register(&"save_slots", "res://addons/wildgrass/save/save_slots_screen.tscn")
	screens.register(&"menu", "res://addons/wildgrass/menu/menu_screen.tscn")
	screens.register(&"options", "res://addons/wildgrass/options/options_screen.tscn")
	screens.register(&"controls", "res://addons/wildgrass/controls/controls_screen.tscn")
	screens.register(&"splash", "res://addons/wildgrass/title/splash_screen.tscn")
	screens.register(&"title", "res://addons/wildgrass/title/title_screen.tscn")
	screens.register(&"language_choice", "res://addons/wildgrass/title/language_choice_screen.tscn")
	screens.register(&"credits", "res://addons/wildgrass/title/credits_screen.tscn")
	screens.register(&"video", "res://addons/wildgrass/video/video_screen.tscn")
	screens.register(&"pokedex", "res://addons/wildgrass/pokedex/pokedex_screen.tscn")
	screens.register(&"trainer_card", "res://addons/wildgrass/party/trainer_card_screen.tscn")
	screens.register(&"pokedex_entry", "res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn")
	screens.register(&"world_map", "res://addons/wildgrass/maps/world_map_screen.tscn")
	screens.register(&"quests", "res://addons/wildgrass/story/quest_book_screen.tscn")
	screens.register(&"mining", "res://addons/wildgrass/mining/mining_screen.tscn")
	screens.register(&"picture_puzzle", "res://addons/wildgrass/games/picture_puzzle_screen.tscn")
	screens.register(&"slot_machine", "res://addons/wildgrass/games/slot_machine_screen.tscn")
	screens.register(&"voltorb_flip", "res://addons/wildgrass/games/voltorb_flip_screen.tscn")
	screens.register(&"location_banner", "res://addons/wildgrass/maps/location_banner.tscn")
	screens.register(&"quest_banner", "res://addons/wildgrass/story/quest_banner.tscn")
	screens.register(&"radar_counter", "res://addons/wildgrass/wild/radar_counter.tscn")
	screens.register(&"timer", "res://addons/wildgrass/events/timer_display.tscn")
	screens.register(&"debug", "res://addons/wildgrass/debug/debug_screen.tscn")
	screens.register(&"species_view", "res://addons/wildgrass/debug/species_view_screen.tscn")


## The engine's parts of a saved game, in the order they are restored.
func _add_parts() -> void:
	save.refused_now = screens.is_open.bind(&"battle")
	save.add_part(&"story", story.state, story.restore, story.reset)
	save.add_part(&"quests", quests.state, quests.restore, quests.reset)
	save.add_part(&"bag", bag.state, bag.restore, bag.reset)
	save.add_part(&"berries", berries.state, berries.restore, berries.reset)
	save.add_part(&"shops", shops.state, shops.restore, shops.reset)
	save.add_part(&"trainer", trainer.state, trainer.restore, trainer.reset)
	save.add_part(&"pokemon", pokemon.state, pokemon.restore, pokemon.reset)
	save.add_part(&"party", party.state, party.restore, party.reset)
	save.add_part(&"pokerus", pokerus.state, pokerus.restore, pokerus.reset)
	save.add_part(&"boxes", boxes.state, boxes.restore, boxes.reset)
	save.add_part(&"pc", pc.saved_state, pc.restore, pc.reset)
	save.add_part(
		&"mystery_gifts", mystery_gifts.saved_state, mystery_gifts.restore, mystery_gifts.reset
	)
	save.add_part(&"daycare", daycare.state, daycare.restore, daycare.reset)
	save.add_part(&"safari", safari.state, safari.restore, safari.reset)
	save.add_part(&"field_steps", field_steps.state, field_steps.restore, field_steps.reset)
	save.add_part(&"clock", clock.state, clock.restore, clock.reset)
	save.add_part(&"daytime", daytime.state, daytime.restore, daytime.reset)
	save.add_part(
		&"temporary_forms", temporary_forms.state, temporary_forms.restore, temporary_forms.reset
	)
	save.add_part(&"weather", weather.state, weather.restore, weather.reset)
	save.add_part(&"pokedex", pokedex.state, pokedex.restore, pokedex.reset)
	save.add_part(&"encounters", encounters.state, encounters.restore, encounters.reset)
	var radar := encounters.radar
	save.add_part(&"radar", radar.saved_state, radar.restore, radar.reset)
	save.add_part(&"honey_trees", honey_trees.state, honey_trees.restore, honey_trees.reset)
	save.add_part(&"zones", zones.state, zones.restore, zones.reset)
	save.add_part(&"nuzlocke", nuzlocke.state, nuzlocke.restore, nuzlocke.reset)
	save.add_part(&"hall_of_fame", hall_of_fame.state, hall_of_fame.restore, hall_of_fame.reset)
	save.add_part(&"mining", mining.state, mining.restore, mining.reset)
	save.add_part(&"followers", followers.state, followers.restore, followers.reset)
	save.add_part(&"ride", ride.state, ride.restore, ride.reset)
	# Before the map: its tile changes kept are shown as it is built.
	save.add_part(&"tiles", tiles.kept.state, tiles.kept.restore, tiles.kept.reset)
	save.add_part(
		&"map", walkers.map_state, walkers.restore_map, walkers.reset_map, walkers.check_map
	)
	save.add_part(&"lights", lights.state, lights.restore, lights.reset)
	save.add_part(&"overlays", overlays.state, overlays.restore, overlays.reset)
	save.add_part(&"screen", screen.state, screen.restore, screen.reset)
	save.add_part(&"look", player_look.state, player_look.restore, player_look.reset)
	save.add_part(&"protagonists", protagonists.state, protagonists.restore, protagonists.reset)
	save.add_part(&"audio", audio.state, audio.restore_state, audio.reset_state)
	save.add_part(&"lists", events.lists.state, events.stop_all, events.stop_all)
	save.add_part(
		&"timer", events.values.timer_state, events.values.restore_timer, events.values.reset_timer
	)
	# After the lists: stopping them all drops the frame until changed.
	save.add_part(
		&"messages", events.messages.state, events.messages.restore, events.messages.reset
	)
	save.loaded.connect(_settle_loaded.unbind(1))
	hooks.add(&"save_summary", &"wildgrass_clock", clock.save_summary)
	hooks.add(&"save_summary", &"wildgrass_map", walkers.map_summary)
	hooks.add(&"save_summary", &"wildgrass_pokedex", pokedex.save_summary)
	hooks.add(&"save_summary", &"wildgrass_zone", zones.save_summary)
	hooks.add(&"save_summary", &"wildgrass_trainer", trainer.save_summary)
	hooks.add(&"save_summary", &"wildgrass_party", party.save_summary)
	hooks.add(&"save_summary", &"wildgrass_look", player_look.save_summary)


## A game loaded: the forms that follow the date are today's, the party's
## and the roaming Pokémon's; those in the boxes as they are made.
func _settle_loaded() -> void:
	pokemon.settle_loaded(party.all())
	var roaming: Array[WgPokemon] = []
	for roamer in encounters.roaming.all():
		roaming.append(roamer.pokemon)
	pokemon.settle_loaded(roaming)


## The engine's entries of the pause menu every game has, in order (the
## autoload adds the Pokémon, Pokédex and Debug entries).
func _add_entries() -> void:
	menu.add_entry(&"exit", "wg.menu.exit", menu.exit)
	menu.add_entry(&"bag", "wg.menu.bag", menu.open_bag, "!bag_locked")
	menu.add_entry(&"save", "wg.menu.save", menu.open_save, "!save_disabled")
	menu.add_entry(&"options", "wg.menu.options", menu.open_options, "", &"save")
