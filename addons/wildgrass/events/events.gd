# gdlint: disable=max-public-methods
# The service a game's scripts and its own commands call into.
## Runs the maps' events (feature 21): chooses each event's page as the
## story changes, starts events (the action key, a step onto or into one, by
## themselves), and runs their lists: one at a time holding the player, the
## parallel ones beside it. Lists run here, not in the events, so a list goes
## on after a warp frees its map.
class_name WgEventsService
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Hooks := preload("res://addons/wildgrass/core/hooks/hooks.gd")
const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Maps := preload("res://addons/wildgrass/maps/maps.gd")
const _Story := preload("res://addons/wildgrass/story/story.gd")
const _Walkers := preload("res://addons/wildgrass/walking/walkers.gd")
const _WalkerHeight := preload("res://addons/wildgrass/walking/walker_height.gd")
const _Clock := preload("res://addons/wildgrass/core/clock/clock.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const _Scripts := preload("res://addons/wildgrass/events/scripts.gd")
const _Sight := preload("res://addons/wildgrass/events/event_sight.gd")
const _Routes := preload("res://addons/wildgrass/events/event_routes.gd")
const _Commons := preload("res://addons/wildgrass/events/event_commons.gd")
const _Triggers := preload("res://addons/wildgrass/events/event_triggers.gd")
const _Values := preload("res://addons/wildgrass/events/event_values.gd")
const _Lists := preload("res://addons/wildgrass/events/event_lists.gd")
const _Messages := preload("res://addons/wildgrass/events/event_messages.gd")
## The local flag of an event erased for good.
const DELETED := &"deleted"

## The group every event of the maps shown is in.
const GROUP := &"wildgrass_events"

## The list holding the player, running or not.
var main: _Run
## The events' scripts, compiled (feature 22).
var scripts: _Scripts
## What a character sees of the player: a trainer's sight.
var sight: _Sight
## Who moves the walkers: the routes imposed and the paths walked.
var routes: _Routes
## The game's common events, and the one wanted next.
var commons: _Commons
## What the player does that starts an event (the action key, a step).
var triggers: _Triggers
## The game's values a list reads (the timer, the map, the play time).
var values: _Values
## The player's hold while the list holding it runs.
var lists: _Lists
## The lists' messages' place, frame and style as a saved game keeps them.
var messages: _Messages
var log: _Log
var maps: _Maps
var story: _Story
var walkers: _Walkers
var tiles: WgTilesService
## Set once the bag exists: money and items for conditions and variables.
var bag: WgBagService
## The items kept at the PC, for the words of scripts.
var pc: WgPcService
## The mystery gifts, for the command that opens their menu.
var mystery_gifts: WgMysteryGiftsService
## The items service: what an item is (set by the engine).
var items: WgItemsService
## The moves service: a TM's move (set by the engine).
var moves: WgMovesService
## Set once the audio exists: a route's sounds.
var audio: WgAudioService
## Set once the dialogue exists: messages and choices.
var dialogue: WgDialogueService:
	set(value):
		dialogue = value
		if value != null:
			value.add_tag(&"look_to", _look_to_tag)
## Where messages show (`top`, `middle`, `bottom`) and whether with their
## frame, as a list's text options set them. Kept by the save (`messages`).
var message_place := "bottom"
var message_frame := true
## The frame the lists' messages show in until changed, a style of the box
## (`MessageFrame_<style>`), over the player's (`WgDialogueService.style`);
## empty: the player's. A game's lasting frame (Studio's
## `$game_system.windowskin_name`); a message without its frame stays bare,
## a message's own options win. Kept by the save (`messages`); none on a
## new game.
var message_style := ""
## The font the lists' messages are written in until changed, a font of the
## box's theme (`MessageText_<font>`); empty: the box's own. A game's
## lasting font (Studio's `apply_message_font(5)`); a message's own options
## win. Not kept by the save, as the reference's window: none on a new game
## or a game loaded.
var message_font := ""
var clock: _Clock
## The texts service, for scripts' words (feature 22); null without one.
var texts: WgTextsService
## Berry trees (feature 28), for the words of scripts.
var berries: WgBerriesService
## The Safari's visits (feature 53), for `WgEventSafari`.
var safari: WgSafariService
## The shops (feature 34), opened by `WgEventShop` and scripts.
var shops: WgShopsService
## The quests (feature 7), for the words of scripts.
var quests: WgQuestsService
## The dynamic lights (feature 40), for the words of scripts.
var lights: WgLightsService
## The map overlays and the map's fog (feature 48), for the commands and
## the words of scripts.
var overlays: WgOverlaysService
## The Pokédex (feature 13), for the words of scripts.
var pokedex: WgPokedexService
## The party, the Pokémon maker and the trainer, for scripts' words
## (feature 23); null without them.
var party: WgPartyService
## The day care, for the words of scripts.
var daycare: WgDaycareService
## The wild encounters an event's wild battle meets (feature 31).
var encounters: WgEncountersService
## The zones and the world maps (feature 38), for the words of scripts.
var zones: WgZonesService
## The battles an event's trainer battle plays (feature 33, step 7), held
## weakly: they hold the events.
var battles: WgBattlesService:
	get:
		return _battles.get_ref() as WgBattlesService if _battles != null else null
	set(value):
		_battles = weakref(value) if value != null else null
## The saved games, for the words of scripts that write the game.
var save: WgSaveService
## The title a list goes back to (`WgEventReturnToTitle`), held weakly: it
## holds the maps the events hold.
var title: WgTitleService:
	get:
		return _title.get_ref() as WgTitleService if _title != null else null
	set(value):
		_title = weakref(value) if value != null else null
## Battles lost that sent the player back (feature 33): a list whose
## battle ended so stops, a parallel one too (its run's `meet()`).
var sent_back := 0
var pokemon: WgPokemonService
var trainer: WgTrainerService
var species: WgSpeciesService
## The screen's effects and the weather, for the screen's commands.
var screen: WgScreenService
var weather: WgWeatherService
## The hour and its tones (feature 16), for the words of scripts.
var daytime: WgDaytimeService
## The followers' line, for scripts' words.
var followers: WgFollowersService
## The particles over characters, for scripts' words.
var particles: WgParticlesService
## How the player looks (feature 24).
var player_look: WgPlayerLookService
## The protagonists played in turn (feature 50), for the words of scripts.
var protagonists: WgProtagonistsService
## The player's ride, for the `ride` command (feature 36).
var ride: WgRideService
## The mining game, for scripts' words.
var mining: WgMiningService
## The honey trees, for scripts' words (feature 42).
var honey_trees: WgHoneyTrees
## Said as an item of kind `event` is used (feature 32): `{item}` is its
## name, `{player}` the player's.
var item_used_text := "wg.bag.used"
## Said instead when its condition does not hold.
var not_now_text := "wg.bag.not_now"

## True while the map stands still (a battle played, given by the engine):
## no list, route or event starting moves on.
var paused: Callable = func() -> bool: return false

var _hooks: _Hooks
var _refresh_wanted := false
var _parallel: Dictionary[WgEvent, _Run] = {}
var _common_parallel: Dictionary[int, _Run] = {}
var _reported: Dictionary[String, bool] = {}
## What the game does of commands with no class, by their code.
var _commands: Dictionary[int, Callable] = {}
var _battles: WeakRef
var _title: WeakRef
## [source, condition] of the maps' scripts not yet compiled.
var _to_compile: Array[Array] = []
## Scripts compiled together that did not all compile: each half compiled
## together on a frame of its own, down to one alone.
var _halves: Array[Array] = []


func _init(
	paths: _Paths,
	logger: _Log,
	hooks: _Hooks,
	maps_service: _Maps,
	story_service: _Story,
	walkers_service: _Walkers,
	clock_service: _Clock
) -> void:
	log = logger
	_hooks = hooks
	maps = maps_service
	story = story_service
	walkers = walkers_service
	tiles = walkers_service.tiles
	clock = clock_service
	scripts = _Scripts.new(logger)
	sight = _Sight.new(self)
	routes = _Routes.new(self, hooks)
	commons = _Commons.new(self, paths)
	triggers = _Triggers.new(self)
	values = _Values.new(self)
	lists = _Lists.new(self)
	messages = _Messages.new(self)
	main = _Run.new(self)
	walkers.events = self
	_hooks.add(&"map_built", &"wildgrass_events", _on_map_built)
	story.changed.connect(_on_story_changed)
	story.restored.connect(_on_story_restored)
	maps.cleared.connect(_on_cleared)
	_hooks.add(&"map_loaded", &"wildgrass_events", _on_map_loaded)
	maps.map_changed.connect(_hide_shared.unbind(1))
	maps.map_changed.connect(_prepare_destinations)
	maps.covered.connect(_compile_ahead)


## Each frame: the timer counted down, pages chosen again if the story
## changed, events started by themselves, the parallel lists and the one
## holding the player advanced.
func advance(delta: float) -> void:
	if paused.call():
		return
	values.advance_timer(delta)
	_refresh_if_wanted()
	routes.prune()
	# While a map changes, its scripts wait for the screen covered.
	if not maps.is_changing:
		_compile_ahead()
	routes.advance(delta)
	var current := events_of(maps.current)
	# A list may free an event before its turn (a warp, a script).
	for event in current:
		if is_instance_valid(event):
			_check_auto(event)
	for event in current:
		if is_instance_valid(event):
			_run_parallel(event, delta)
	_run_common_parallel(delta)
	if not main.is_running():
		_start_wanted()
		_start_next()
	if main.is_running():
		lists.hold_player()
		main.advance(delta)
		# The next list starts as this one ends, the pages chosen again first:
		# an autorun never lets the player go between its runs.
		if not main.is_running():
			_refresh_if_wanted()
			_start_next()
		# A transfer ends every hold: the list still running holds the player
		# again before it can step.
		if main.is_running():
			lists.hold_player()


## The story changed by a parallel list (a trainer's watch): an autorun page
## it shows starts in this frame, the player never stepping on meanwhile.
func _start_wanted() -> void:
	if not _refresh_wanted:
		return
	_refresh_if_wanted()
	for event in events_of(maps.current):
		_check_auto(event)


func _refresh_if_wanted() -> void:
	if _refresh_wanted:
		_refresh_wanted = false
		for event in shown():
			refresh(event)


## Every event of the maps shown.
func shown() -> Array[WgEvent]:
	var found: Array[WgEvent] = []
	for map: WgMap in [maps.current] + maps.neighbours:
		found.append_array(events_of(map))
	return found


## The events of `map`, by number.
func events_of(map: WgMap) -> Array[WgEvent]:
	var found: Array[WgEvent] = []
	if map == null or not is_instance_valid(map):
		return found
	_collect(map, found)
	found.sort_custom(func(a: WgEvent, b: WgEvent) -> bool: return a.event_id < b.event_id)
	return found


## Shows the last page of `event` whose condition holds; nothing changes when
## it is the page already shown.
func refresh(event: WgEvent) -> void:
	var chosen: WgEventPage = null
	if not event.erased and not event.shared:
		for index in range(event.pages.size() - 1, -1, -1):
			var page := event.pages[index]
			if page != null and story.check(page.condition, event):
				chosen = page
				break
	if chosen == event.page:
		return
	event.apply_page(chosen)
	_parallel.erase(event)
	routes.set_moves(event)


## Removes `event` until its map is built again.
func erase(event: WgEvent) -> void:
	event.erased = true
	refresh(event)


## Erases `event` for good: its map, built again, leaves it out too (kept by
## the save, as its local flag `deleted`).
func erase_forever(event: WgEvent) -> void:
	story.set_flag(story.local(event, DELETED))
	erase(event)


## Starts `event`: it runs once the list holding the player is free.
func start(event: WgEvent) -> void:
	if event.page == null or event.page.commands.is_empty():
		return
	event.starting = true
	lists.hold_player()


## The action key: the event the player faces (across a counter too), an
## action one or one that starts when bumped into, else an action one under
## the player that can be stepped on. True if one starts.
func start_by_action(walker: WgWalker) -> bool:
	return triggers.by_action(walker)


## Has `walker` find its way to `target` (a world cell, or a walker) and
## walk it, before any route imposed on it, as the reference's path
## requests (see `events/path.gd`): searched over a few frames, searched
## again when its way is blocked, until it stands within `radius` cells of
## `target`. `WgEventWaitForMoves` waits for it, searching included.
## Options: `radius` (0), `running` (an event at RPG Maker's speed 4, the
## player running), `tries` (searches when none is found, 5; -1 or
## `&"infinity"`: until one is), `away` (true: fleeing `target`, until
## farther than `radius`), `edge` (a way, `Vector2i.UP` toward the top…:
## until on or past `target`'s line that way, as a map's edge).
func walk_path(walker: WgWalker, target: Variant, options := {}) -> void:
	routes.walk_path(walker, target, options)


## Runs common event `number` as soon as no list holds the player and no
## screen is open (back on the map), before any event starting.
func start_common(number: int) -> void:
	commons.wanted = number


## Has `run` do what commands of `code` with no class of the engine's
## (`WgEventRaw`, an import's) do, in every list: called with the list
## running and a copy of the command's parameters, awaited, the list waiting
## until it ends. One code, one callable: the last given.
func add_command(code: int, run: Callable) -> void:
	_commands[code] = run


## What `add_command()` gave for `code`; invalid if nothing, or if its
## object is gone.
func command_of(code: int) -> Callable:
	return _commands.get(code, Callable())


## Called by a mover as `walker` could not step toward `direction`: an
## event touch event walking into the player starts.
func bumped(walker: WgWalker, direction: Vector2i) -> void:
	if not walker is WgEvent or main.is_running():
		return
	var event := walker as WgEvent
	var player := maps.traveller as WgWalker
	if (
		event.page != null
		and event.page.trigger == WgEventPage.Trigger.EVENT_TOUCH
		and player != null
		and player.cell == event.cell + direction
		and not (event.is_jumping and event.is_stepped_on())
	):
		start(event)


## The character a command names, for a list run by `event`: -1 the
## player, unless the filter hook `command_player(player, event)` names
## another.
func character(number: int, event: WgEvent) -> WgWalker:
	if number < 0:
		var player := maps.traveller as WgWalker
		return _hooks.filter(&"command_player", player, [event]) as WgWalker
	if number == 0:
		return event
	var map: WgMap = _map_of(event) if event != null else maps.current
	for other in events_of(map):
		if other.event_id == number:
			return other
	return null


## The options of a message a list shows.
func message_options() -> Dictionary:
	var options := {"place": message_place}
	if not message_frame:
		options["style"] = "transparent"
	elif not message_style.is_empty():
		options["style"] = message_style
	if not message_font.is_empty():
		options["font"] = message_font
	return options


## What a command cannot do yet: logged once.
func report_unsupported(what: String) -> void:
	if _reported.has(what):
		return
	_reported[what] = true
	log.warn(&"events", "not handled yet: %s" % what)


func money() -> int:
	return int(bag.money) if bag != null else 0


func has_item(item: StringName) -> bool:
	return bag != null and bool(bag.has(item))


func item_count(item: StringName) -> int:
	return int(bag.count(item)) if bag != null else 0


## The cell of `walker`'s map's origin: commands count cells from it.
func map_origin_of(walker: WgWalker) -> Vector2i:
	var map := _map_of(walker)
	return tiles.cell_of(map.global_position) if map != null else Vector2i.ZERO


func terrain_tag(walker: WgWalker) -> int:
	var tag: Variant = tiles.data(walker.cell, &"terrain_tag")
	return int(tag) if tag != null else 0


func _on_map_built(map: Node, built_id: StringName = &"") -> void:
	var found: Array[WgEvent] = []
	_collect(map, found)
	var map_id: StringName = built_id if not built_id.is_empty() else maps.id_of(map as WgMap)
	for event in found:
		var place := (
			event.local_place()
			if not event.local_place().is_empty()
			else String(map.get_path_to(event))
		)
		event.erased = story.has(_Story.local_on(map_id, place, DELETED))
		event.page = null
		refresh(event)
		for shown in event.pages:
			_queue_scripts(shown.commands, shown.move_route)
	_lead_followers(found)


## A map stands beside the others: where its events start, and those of a
## neighbour starting on the current map's cells hidden.
func _on_map_loaded(map: WgMap) -> void:
	for event in events_of(map):
		event.start = event.global_position - map.global_position
	_hide_shared()


## Linked maps sharing cells (the `map` config's `link_overlap`): the
## neighbours' events that start on the current map's cells are not there,
## as the reference's; back once their map is the current one.
func _hide_shared() -> void:
	if maps.current == null:
		return
	var own := maps.rect(maps.current)
	for map: WgMap in [maps.current] + maps.neighbours:
		for event in events_of(map):
			var hidden := map != maps.current and own.has_point(map.global_position + event.start)
			if event.shared != hidden:
				event.shared = hidden
				refresh(event)


## Each event of a map just built that follows another (`follows`) is led by
## it, as the reference links them as its map loads: an erased one, or one
## following itself, an event erased or none, follows no one.
func _lead_followers(found: Array[WgEvent]) -> void:
	if walkers == null:
		return
	var by_number := {}
	for event in found:
		if event.event_id > 0 and not event.erased:
			by_number[event.event_id] = event
	for event in found:
		# Following itself: none, its own follower kept (`lead` would let it go).
		if event.follows <= 0 or event.follows == event.event_id or event.erased:
			continue
		walkers.lead(by_number.get(event.follows), event)


## The scripts of `commands` and the routes in them (and `route`), to compile
## ahead, all together: compiling one takes some milliseconds, a list
## running several at its first run held the frame.
func _queue_scripts(commands: Array[WgEventCommand], route: WgMoveRoute = null) -> void:
	for command in commands:
		if command is WgEventScript:
			_to_compile.append([(command as WgEventScript).source, false])
		elif command is WgEventIf:
			var asked := command as WgEventIf
			if asked.kind == WgEventIf.Kind.SCRIPT:
				_to_compile.append([asked.source, true])
			_queue_scripts(asked.terms)
		elif command is WgEventMoveRoute:
			_queue_route((command as WgEventMoveRoute).route)
	_queue_route(route)


func _queue_route(route: WgMoveRoute) -> void:
	if route == null:
		return
	for step in route.steps:
		if step.kind == WgMoveStep.Kind.CALL and not step.call.strip_edges().is_empty():
			_to_compile.append([step.call, false])


## Compiles every script queued, together, in about the time of one alone:
## as a warp's screen is covered (with no transition, in the frame of the
## cut), else on the frame after a map is built (a neighbour). If one does
## not compile, each half is tried on a frame of its own, down to one alone.
func _compile_ahead() -> void:
	var batch: Array[Array] = _to_compile
	if batch.is_empty():
		if _halves.is_empty():
			return
		batch = _halves.pop_back()
	else:
		_to_compile = []
	if scripts.prepare_all(batch):
		return
	@warning_ignore("integer_division")
	var half := batch.size() / 2
	_halves.append(batch.slice(half))
	_halves.append(batch.slice(0, half))


## `[look_to=3]` in a message: the player turns toward event 3 of the map
## of the list holding it (0 does nothing, as Studio's).
func _look_to_tag(value: String) -> void:
	var number := value.to_int()
	var player := maps.traveller as WgWalker
	if number <= 0 or player == null:
		return
	var target := character(number, main.event)
	if target != null:
		player.turn_toward(target)


func _on_story_changed(_name: StringName) -> void:
	_refresh_wanted = true


func _on_story_restored() -> void:
	_refresh_wanted = true


func _on_cleared() -> void:
	_parallel.clear()
	lists.forget()


## Stops every list and every route imposed: a game started or loaded keeps
## nothing of the one before. The `lists` part of a saved game: nothing is
## kept, its restore and reset stop all.
func stop_all(_saved: Dictionary = {}) -> void:
	if main.is_running():
		main.finish()
	main = _Run.new(self)
	_parallel.clear()
	_common_parallel.clear()
	commons.wanted = 0
	commons.wanted_list = []
	lists.unlock()
	message_style = ""
	message_font = ""
	# Routes imposed and paths end; the events' own ways of moving stay: a
	# game loaded after its map is built keeps its characters walking.
	routes.stop_all()


## The maps the events of `map` transfer to, named in their pages, read
## ahead (`maps.prepare`): the transfer then reads no file.
func _prepare_destinations(map: WgMap) -> void:
	if map == null:
		return
	var found: Array[WgEvent] = []
	_collect(map, found)
	var targets: Array[StringName] = []
	for event in found:
		for page in event.pages:
			for command in page.commands if page != null else []:
				var transfer := command as WgEventTransfer
				if transfer != null and not transfer.by_variables and not transfer.map in targets:
					targets.append(transfer.map)
	for target in targets:
		maps.prepare(target)


func _collect(node: Node, found: Array[WgEvent]) -> void:
	for child: Node in node.get_children():
		if child is WgEvent:
			found.append(child)
		_collect(child, found)


## An autorun page starts its event; an event touch one under the player,
## stepped on, met (`WgWalker.height`), does too.
func _check_auto(event: WgEvent) -> void:
	if event.page == null or event.starting:
		return
	if event.page.trigger == WgEventPage.Trigger.AUTORUN:
		event.starting = not event.page.commands.is_empty()
	elif event.page.trigger == WgEventPage.Trigger.EVENT_TOUCH and not maps.is_changing:
		var player := maps.traveller as WgWalker
		if (
			player != null
			and player.cell == event.cell
			and event.is_stepped_on()
			and _WalkerHeight.meets(
				walkers.tiles, player, player.cell, player.level, event, event.level
			)
		):
			event.starting = true


func _run_parallel(event: WgEvent, delta: float) -> void:
	if event.page == null or event.page.trigger != WgEventPage.Trigger.PARALLEL:
		return
	if not _parallel.has(event):
		_parallel[event] = _Run.new(self)
	var run := _parallel[event]
	if not run.is_running():
		run.setup(event.page.commands, event)
	run.advance(delta)


func _run_common_parallel(delta: float) -> void:
	for number in commons.numbers():
		var common := commons.common_event(number)
		if (
			common == null
			or common.trigger != WgCommonEvent.Trigger.PARALLEL
			or not story.has(common.switch)
		):
			_common_parallel.erase(number)
			continue
		if not _common_parallel.has(number):
			_common_parallel[number] = _Run.new(self)
		var run := _common_parallel[number]
		if not run.is_running():
			run.setup(common.commands, null)
		run.advance(delta)


## The main list takes the common event wanted, once no screen is open
## (nothing starts before it); else the first event starting on the map
## shown, by number; else a common event that runs by itself while its
## switch is on.
func _start_next() -> void:
	if commons.is_common_wanted() and not walkers.screens.stack().is_empty():
		return
	if not commons.wanted_list.is_empty():
		var listed := commons.wanted_list
		commons.wanted_list = []
		main.setup(listed, null)
		return
	if commons.wanted > 0:
		var wanted := commons.common_event(commons.wanted)
		commons.wanted = 0
		if wanted != null:
			main.setup(wanted.commands, null)
			return
	for event in events_of(maps.current):
		if not event.starting:
			continue
		event.starting = false
		if event.page == null:
			continue
		if event.page.trigger < WgEventPage.Trigger.AUTORUN:
			lists.lock(event)
		main.setup(event.page.commands, event)
		return
	for number in commons.numbers():
		var common := commons.common_event(number)
		if (
			common != null
			and common.trigger == WgCommonEvent.Trigger.AUTORUN
			and story.has(common.switch)
		):
			main.setup(common.commands, null)
			return
	lists.release_player()


static func _map_of(node: Node) -> WgMap:
	var at := node
	while at != null and not at is WgMap:
		at = at.get_parent()
	return at as WgMap
