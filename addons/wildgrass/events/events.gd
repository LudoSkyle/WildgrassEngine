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
const _Clock := preload("res://addons/wildgrass/core/clock/clock.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const _Mover := preload("res://addons/wildgrass/events/mover.gd")
const _Scripts := preload("res://addons/wildgrass/events/scripts.gd")
const _Path := preload("res://addons/wildgrass/events/path.gd")
## The local flag of an event erased for good.
const DELETED := &"deleted"

## The group every event of the maps shown is in.
const GROUP := &"wildgrass_events"

## The list holding the player, running or not.
var main: _Run
## The events' scripts, compiled (feature 22).
var scripts: _Scripts
var log: _Log
var maps: _Maps
var story: _Story
var walkers: _Walkers
var tiles: WgTilesService
## Set once the bag exists: money and items for conditions and variables.
var bag: WgBagService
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
## frame, as a list's text options set them.
var message_place := "bottom"
var message_frame := true
var clock: _Clock

var _paths: _Paths
var _hooks: _Hooks
var _refresh_wanted := false
var _parallel: Dictionary[WgEvent, _Run] = {}
## Who moves each walker moving by itself or along a route imposed.
var _movers: Dictionary[WgWalker, _Mover] = {}
var _common_parallel: Dictionary[int, _Run] = {}
var _commons: Dictionary[int, WgCommonEvent] = {}
var _commons_listed := false
var _reported: Dictionary[String, bool] = {}
## The event the main list runs for, when the player started it.
var _locked: WgEvent
## The player's hold while the main list runs: [walker, number].
var _hold: Array = []
## The texts service, for scripts' words (feature 22); null without one.
var texts: WgTextsService
## Berry trees (feature 28), for the words of scripts.
var berries: WgBerriesService
## The party, the Pokémon maker and the trainer, for scripts' words
## (feature 23); null without them.
var party: WgPartyService
## The wild encounters an event's wild battle meets (feature 31).
var encounters: WgEncountersService
var pokemon: WgPokemonService
var trainer: WgTrainerService
var species: WgSpeciesService
## The screen's effects and the weather, for the screen's commands.
var screen: WgScreenService
var weather: WgWeatherService
## The followers' line, for scripts' words.
var followers: WgFollowersService
## The particles over characters, for scripts' words.
var particles: WgParticlesService
## How the player looks (feature 24).
var player_look: WgPlayerLookService
## Said as an item of kind `event` is used (feature 32): `{item}` is its
## name, `{player}` the player's.
var item_used_text := "wg.bag.used"
## Said instead when its condition does not hold.
var not_now_text := "wg.bag.not_now"
## A common event to run first as soon as no list holds the player and no
## screen is open.
var _common_wanted := 0
## Time not yet counted in the paths' ticks.
var _path_time := 0.0
## [source, condition] of the maps' scripts not yet compiled.
var _to_compile: Array[Array] = []
## A frame's time compiling scripts ahead, at most, in microseconds.
const COMPILE_BUDGET_USEC := 3000
## This service's budget: `COMPILE_BUDGET_USEC`, which a test raises.
var compile_budget_usec := COMPILE_BUDGET_USEC


func _init(paths: _Paths, logger: _Log, hooks: _Hooks, maps_service: _Maps, story_service: _Story, walkers_service: _Walkers, clock_service: _Clock) -> void:
	_paths = paths
	log = logger
	_hooks = hooks
	maps = maps_service
	story = story_service
	walkers = walkers_service
	tiles = walkers_service.tiles
	clock = clock_service
	scripts = _Scripts.new(logger)
	main = _Run.new(self)
	walkers.events = self
	_hooks.add(&"map_built", &"wildgrass_events", _on_map_built)
	story.changed.connect(_on_story_changed)
	story.restored.connect(_on_story_restored)
	maps.cleared.connect(_on_cleared)


## Each frame: pages chosen again if the story changed, events started by
## themselves, the parallel lists and the one holding the player advanced.
func advance(delta: float) -> void:
	if _refresh_wanted:
		_refresh_wanted = false
		for event in shown():
			refresh(event)
	_prune_movers()
	_compile_ahead(compile_budget_usec)
	_advance_paths(delta)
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
		_start_next()
	if main.is_running():
		_hold_player()
		main.advance(delta)
		# A transfer ends every hold: the list still running holds the player
		# again before it can step.
		if main.is_running():
			_hold_player()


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
	if not event.erased:
		for index in range(event.pages.size() - 1, -1, -1):
			var page := event.pages[index]
			if page != null and story.check(page.condition, event):
				chosen = page
				break
	if chosen == event.page:
		return
	event.apply_page(chosen)
	_parallel.erase(event)
	_set_moves(event)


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
	_hold_player()


## The action key: the event the player faces (across a counter too), else
## one under the player that can be stepped on. True if one starts.
func start_by_action(walker: WgWalker) -> bool:
	if main.is_running():
		return false
	var cell := walker.cell + walker.facing
	for at: Vector2i in [cell, cell + walker.facing]:
		for event in _at(at):
			if event.page.trigger == WgEventPage.Trigger.ACTION and not event.is_stepped_on():
				start(event)
				return true
		if at == cell and tiles.data(cell, &"counter") != true:
			break
	for event in _at(walker.cell):
		if event.page.trigger == WgEventPage.Trigger.ACTION and event.is_stepped_on():
			start(event)
			return true
	return false


## A step of the traveller ends on its cell: an event stepped on there
## starts. True if one does.
func touch_here(walker: WgWalker) -> bool:
	if main.is_running():
		return false
	for event in _at(walker.cell):
		if _touched_by(event) and event.is_stepped_on():
			start(event)
			return true
	return false


## A step of the traveller toward `direction` failed: an event it bumps into
## there starts. True if one does.
func touch_there(walker: WgWalker, direction: Vector2i) -> bool:
	if main.is_running():
		return false
	for event in _at(walker.cell + direction):
		if _touched_by(event) and not event.is_stepped_on():
			start(event)
			return true
	return false


## Has `walker` (the player or an event) follow `route` now; its own way of
## moving waits until the route ends.
func force_route(walker: WgWalker, route: WgMoveRoute) -> void:
	var mover := _movers.get(walker) as _Mover
	if mover == null:
		mover = _Mover.new(self, walker)
		_movers[walker] = mover
	walkers.drive(walker, mover.drive)
	mover.force(route)


## True while a walker follows a route a command imposed, or a path.
func any_forced_route() -> bool:
	_prune_movers()
	for mover: _Mover in _movers.values():
		if mover.forced != null or mover.path != null:
			return true
	return false


## True while `walker` follows a route a command imposed, or a path.
func is_forced(walker: WgWalker) -> bool:
	_prune_movers()
	var mover := _movers.get(walker) as _Mover
	return mover != null and (mover.forced != null or mover.path != null)


## Has `walker` find its way to `target` (a world cell, or a walker) and
## walk it, before any route imposed on it, as the reference's path
## requests (see `events/path.gd`): searched over a few frames, searched
## again when its way is blocked, until it stands within `radius` cells of
## `target`. `WgEventWaitForMoves` waits for it, searching included.
## Options: `radius` (0), `running` (an event at RPG Maker's speed 4, the
## player running), `tries` (searches when none is found, 5; -1 or
## `&"infinity"`: until one is).
func walk_path(walker: WgWalker, target: Variant, options := {}) -> void:
	if walker == null or not (target is Vector2i or target is WgWalker):
		return
	var walking := _Path.new(walker, _hooks, options)
	if target is WgWalker:
		walking.to_walker(target)
	else:
		walking.to_cell(target)
	var mover := _movers.get(walker) as _Mover
	if mover == null:
		mover = _Mover.new(self, walker)
		_movers[walker] = mover
	walkers.drive(walker, mover.drive)
	mover.walk_path(walking)


## The route or the moves of its own of `walker` wait `ticks` of RPG
## Maker's (the reference's character's wait): nothing for a walker with
## neither. In a route's step, the step takes its tick.
func wait_moves(walker: WgWalker, ticks: int) -> void:
	var mover := _movers.get(walker) as _Mover
	if mover != null:
		mover.wait(ticks)


## `walker` stops following its path, if it has one.
func stop_path(walker: WgWalker) -> void:
	var mover := _movers.get(walker) as _Mover
	if mover == null or mover.path == null:
		return
	mover.end_path()
	route_ended(walker)


## The paths' ticks, at RPG Maker's 60 a second: one ended stops.
func _advance_paths(delta: float) -> void:
	_path_time += delta
	while _path_time >= _Mover.TICK * 0.999:
		_path_time -= _Mover.TICK
		for walker: WgWalker in _movers.keys():
			var mover := _movers[walker]
			if mover.path == null:
				continue
			mover.path.tick()
			if mover.path.ended:
				stop_path(walker)


## True if `watcher` sees the player, as RPG Maker's trainers do: the
## player within `reach` cells ahead of it (its own cell counted) on its
## level, and the first cell it could not step from, going ahead, next to
## the player's. `side`: in a band that wide on each side, the way blocked
## somewhere or the watcher through. The action key, pressed by the player
## facing it, is seen too.
func sees_player(watcher: WgWalker, reach: int, side := 0) -> bool:
	var player := maps.traveller as WgWalker
	if player == null or watcher == null or player == watcher:
		return false
	var off := watcher.cell - player.cell
	if absi(off.x) > reach or absi(off.y) > reach or watcher.level != player.level:
		return false
	if Input.is_action_just_pressed(&"ui_accept") and player.cell + player.facing == watcher.cell:
		return true
	var ahead := watcher.facing
	var across := Vector2i(ahead.y, ahead.x)
	var cells: Array[Vector2i] = []
	for line in range(-side, side + 1):
		for step in reach + 1:
			cells.append(watcher.cell + across * line + ahead * step)
	if not player.cell in cells:
		return false
	var through := watcher.through and watcher.passes_walls
	var blocked := -1
	for index in cells.size():
		if not through and not tiles.can_step(cells[index], ahead, watcher.level, watcher):
			blocked = index
			break
	if side > 0:
		return blocked >= 0 or through
	if blocked < 0:
		return false
	var gap := cells[blocked] - player.cell
	return absi(gap.x) <= 1 and absi(gap.y) <= 1


## True if the player is on the line `direction` from `watcher`, at most
## `reach` cells, whatever stands between.
func player_in_line(watcher: WgWalker, reach: int, direction: Vector2i) -> bool:
	var off: Variant = _player_offset(watcher)
	if off == null:
		return false
	var along: int = off.x * direction.x + off.y * direction.y
	return off - direction * along == Vector2i.ZERO and along >= 0 and along <= reach


## True if the player is at most `size.x` cells across and `size.y` along
## from `watcher`.
func player_in_rect(watcher: WgWalker, size: Vector2i) -> bool:
	var off: Variant = _player_offset(watcher)
	return off != null and absi(off.x) <= size.x and absi(off.y) <= size.y


## True if the player's distance to `watcher`, squared, is at most
## `distance_squared`.
func player_in_circle(watcher: WgWalker, distance_squared: int) -> bool:
	var off: Variant = _player_offset(watcher)
	return off != null and off.x * off.x + off.y * off.y <= distance_squared


## Runs `source`, a route step's script, for `walker` at once: it does not
## wait for it.
func run_step_script(walker: WgWalker, source: String) -> void:
	var map := _map_of(walker)
	var place := "%s %s, a route's step" % [maps.id_of(map) if map != null else &"", walker.name]
	var made := scripts.make(source, false, place, self, null, walker as WgEvent, {})
	if made != null:
		made.moving = walker
		made.call(&"run")


## Runs common event `number` as soon as no list holds the player and no
## screen is open (back on the map), before any event starting.
func start_common(number: int) -> void:
	_common_wanted = number


## True while a common event waits to start (`start_common()`): a screen
## that sees it after its work closes, back to the map (feature 32).
func is_common_wanted() -> bool:
	return _common_wanted > 0


## Uses an item of kind `event` (feature 32): if its `data.condition` holds
## (a story condition; empty: always), says it is used and starts its
## common event `data.common_event`, to run once the screens are closed;
## else says it is not the time. False if not used: the condition failing,
## no such common event (logged).
func use_item(id: StringName) -> bool:
	var found: WgItem = items.item(id) if items != null else null
	if found == null:
		return false
	var number := int(found.data.get("common_event", 0))
	if common_event(number) == null:
		log.error(&"events", "%s: no common event %d to start" % [id, number])
		return false
	if not story.check(str(found.data.get("condition", ""))):
		if dialogue != null:
			await dialogue.say(not_now_text)
		return false
	if dialogue != null:
		await dialogue.say(item_used_text, {"values": {"item": found.name}})
	start_common(number)
	return true


## Called by a mover as the route imposed on `walker` ends.
func route_ended(walker: WgWalker) -> void:
	var mover := _movers.get(walker) as _Mover
	if mover != null and not mover.is_needed():
		_movers.erase(walker)
		walkers.undrive(walker)


## Called by a mover as `walker` could not step toward `direction`: an
## event touch event walking into the player starts.
func bumped(walker: WgWalker, direction: Vector2i) -> void:
	if not walker is WgEvent or main.is_running():
		return
	var event := walker as WgEvent
	var player := maps.traveller as WgWalker
	if event.page != null and event.page.trigger == WgEventPage.Trigger.EVENT_TOUCH and player != null and player.cell == event.cell + direction \
			and not (event.is_jumping and event.is_stepped_on()):
		start(event)


## Called by a run as it ends.
func run_finished(run: _Run) -> void:
	if run != main:
		return
	if _locked != null and is_instance_valid(_locked):
		_locked.unlock()
	_locked = null
	_release_player()


## The character a command names, for a list run by `event`.
func character(number: int, event: WgEvent) -> WgWalker:
	if number < 0:
		return maps.traveller as WgWalker
	if number == 0:
		return event
	var map: WgMap = _map_of(event) if event != null else maps.current
	for other in events_of(map):
		if other.event_id == number:
			return other
	return null


## Common event `number`, or null (logged once).
func common_event(number: int) -> WgCommonEvent:
	if not _commons.has(number):
		var path := _paths.resolve(&"common_events", "%d.tres" % number)
		var loaded: Resource = load(path) if ResourceLoader.exists(path) else null
		if not loaded is WgCommonEvent:
			report_unsupported("common event %d (no %s)" % [number, path])
			return null
		_commons[number] = loaded
	return _commons[number]


## The options of a message a list shows.
func message_options() -> Dictionary:
	var options := {"place": message_place}
	if not message_frame:
		options["style"] = "transparent"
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


## The timer's seconds, or null while it is off.
func timer_seconds() -> Variant:
	report_unsupported("the timer")
	return null


## The cell of `walker`'s map's origin: commands count cells from it.
func map_origin_of(walker: WgWalker) -> Vector2i:
	var map := _map_of(walker)
	return tiles.cell_of(map.global_position) if map != null else Vector2i.ZERO


func terrain_tag(walker: WgWalker) -> int:
	var tag: Variant = tiles.data(walker.cell, &"terrain_tag")
	return int(tag) if tag != null else 0


func game_value(which: int) -> int:
	match which:
		WgEventSetVariables.Game.MAP_ID:
			var digits := String(maps.current_id).right(3)
			return int(digits) if digits.is_valid_int() else 0
		WgEventSetVariables.Game.MONEY:
			return money()
		WgEventSetVariables.Game.PLAY_TIME:
			return int(clock.seconds) if clock != null else 0
	report_unsupported("game value %s" % WgEventSetVariables.Game.keys()[which])
	return 0


## Moves `event` as its page says: a mover while it moves by itself,
## else its page's pace; a route imposed on it ends.
func _set_moves(event: WgEvent) -> void:
	var moved: WgWalker = event
	var mover := _movers.get(moved) as _Mover
	if event.page != null and event.page.move_type != WgEventPage.MoveType.FIXED or mover != null and mover.path != null:
		if mover == null:
			mover = _Mover.new(self, event)
			_movers[moved] = mover
		mover.set_page(event.page)
		walkers.drive(event, mover.drive)
		return
	if mover != null:
		_movers.erase(moved)
		walkers.undrive(event)
	event.pace = _Mover.pace_of(event.page.move_speed) if event.page != null else 0.0


## Forgets the movers of walkers freed with their map.
## The player's cell less `watcher`'s, or null if either is missing.
func _player_offset(watcher: WgWalker) -> Variant:
	var player := maps.traveller as WgWalker
	if player == null or watcher == null:
		return null
	return player.cell - watcher.cell


## A typed dictionary cannot erase a freed key: the living are kept instead.
func _prune_movers() -> void:
	if _movers.keys().all(func(walker: Variant) -> bool: return is_instance_valid(walker)):
		return
	var living: Dictionary[WgWalker, _Mover] = {}
	for walker: Variant in _movers.keys():
		if is_instance_valid(walker):
			living[walker] = _movers[walker]
	_movers = living


func _on_map_built(map: Node, built_id: StringName = &"") -> void:
	var found: Array[WgEvent] = []
	_collect(map, found)
	var map_id: StringName = built_id if not built_id.is_empty() else maps.id_of(map as WgMap)
	for event in found:
		var place := event.local_place() if not event.local_place().is_empty() else String(map.get_path_to(event))
		event.erased = story.has(_Story.local_on(map_id, place, DELETED))
		event.page = null
		refresh(event)
		for shown in event.pages:
			_queue_scripts(shown.commands, shown.move_route)


## The scripts of `commands` and the routes in them (and `route`), to compile
## ahead, a few each frame: compiling one takes some milliseconds, a list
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


## Compiles queued scripts for `budget_usec` at most.
func _compile_ahead(budget_usec: int) -> void:
	var started := Time.get_ticks_usec()
	while not _to_compile.is_empty() and Time.get_ticks_usec() - started < budget_usec:
		var next: Array = _to_compile.pop_back()
		scripts.prepare(next[0], next[1])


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
	_locked = null
	_release_player()


## Stops every list and every route imposed: a game started or loaded keeps
## nothing of the one before. The `lists` part of a saved game: nothing is
## kept, its restore and reset stop all.
func stop_all(_saved: Dictionary = {}) -> void:
	if main.is_running():
		main.finish()
	main = _Run.new(self)
	_parallel.clear()
	_common_parallel.clear()
	_common_wanted = 0
	if _locked != null and is_instance_valid(_locked):
		_locked.unlock()
	_locked = null
	_release_player()
	# Routes imposed and paths end; the events' own ways of moving stay: a
	# game loaded after its map is built keeps its characters walking.
	for walker: Variant in _movers.keys():
		var mover := _movers[walker] as _Mover
		if not is_instance_valid(walker):
			continue
		mover.end_path()
		mover.forced = null
		if not mover.is_needed():
			walkers.undrive(walker)
	_prune_movers()
	for walker: WgWalker in _movers.keys():
		if not _movers[walker].is_needed():
			_movers.erase(walker)


func lists_state() -> Dictionary:
	return {}


func _collect(node: Node, found: Array[WgEvent]) -> void:
	for child: Node in node.get_children():
		if child is WgEvent:
			found.append(child)
		_collect(child, found)


## The events showing on `cell`, on any map shown.
func _at(cell: Vector2i) -> Array[WgEvent]:
	var found: Array[WgEvent] = []
	for event in shown():
		if event.page != null and event.cell == cell:
			found.append(event)
	return found


static func _touched_by(event: WgEvent) -> bool:
	return event.page.trigger in [WgEventPage.Trigger.TOUCH, WgEventPage.Trigger.EVENT_TOUCH]


## An autorun page starts its event; an event touch one under the player,
## stepped on, does too.
func _check_auto(event: WgEvent) -> void:
	if event.page == null or event.starting:
		return
	if event.page.trigger == WgEventPage.Trigger.AUTORUN:
		event.starting = not event.page.commands.is_empty()
	elif event.page.trigger == WgEventPage.Trigger.EVENT_TOUCH and not maps.is_changing:
		var player := maps.traveller as WgWalker
		if player != null and player.cell == event.cell and event.is_stepped_on():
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
	for number in _common_numbers():
		var common := common_event(number)
		if common == null or common.trigger != WgCommonEvent.Trigger.PARALLEL or not story.has(common.switch):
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
	if _common_wanted > 0 and not walkers.screens.stack().is_empty():
		return
	if _common_wanted > 0:
		var wanted := common_event(_common_wanted)
		_common_wanted = 0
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
			_locked = event
			event.lock(maps.traveller as Node2D)
		main.setup(event.page.commands, event)
		return
	for number in _common_numbers():
		var common := common_event(number)
		if common != null and common.trigger == WgCommonEvent.Trigger.AUTORUN and story.has(common.switch):
			main.setup(common.commands, null)
			return
	_release_player()


## The numbers of the common events the game has, in order.
func _common_numbers() -> Array[int]:
	if not _commons_listed:
		_commons_listed = true
		var folder := _paths.resolve(&"common_events", "")
		for file in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
			var base := file.trim_suffix(".remap").get_basename()
			if file.trim_suffix(".remap").get_extension() == "tres" and base.is_valid_int():
				common_event(int(base))
	var numbers: Array[int] = []
	for number: int in _commons:
		if _commons[number] != null and _commons[number].trigger != WgCommonEvent.Trigger.NONE:
			numbers.append(number)
	numbers.sort()
	return numbers


func _hold_player() -> void:
	var player := maps.traveller as WgWalker
	if player == null or (not _hold.is_empty() and _hold[0] == player and walkers.is_busy(player)):
		return
	_hold = [player, walkers.occupy(player, self)]


func _release_player() -> void:
	if _hold.is_empty():
		return
	if is_instance_valid(_hold[0]):
		walkers.release(_hold[0], _hold[1])
	_hold = []


static func _map_of(node: Node) -> WgMap:
	var at := node
	while at != null and not at is WgMap:
		at = at.get_parent()
	return at as WgMap
