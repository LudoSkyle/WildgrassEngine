# gdlint: disable=max-public-methods
# The scripts' API: each public method is a command a game's script calls.
## The words an event's scripts use (feature 22): the engine's own, for any
## game. A script runs as a class extending the project's script context
## (the setting `wildgrass/events/script_context`, this one by default); a
## module or a game extends it with words of its own.
class_name WgScriptContext
extends RefCounted

## The project setting naming the script context: a script extending this
## one; empty for this one.
const SETTING := "wildgrass/events/script_context"
## RPG Maker's fade, as a transfer's: 20 ticks.
const DISSOLVE_SECONDS := 20.0 / 60.0
const _Run := preload("res://addons/wildgrass/events/event_run.gd")

## The event running the script, or null (a common event; its map left).
var this: WgEvent
## The character whose route runs the script (a route's step), the player
## too; null in a list.
var moving: WgWalker
## Kept for the whole list: what a script leaves for the next to read.
var memory: Dictionary = {}
## The player, null before a game starts.
var player: WgWalker:
	get:
		return _events().maps.traveller as WgWalker if _events() != null else null
## The player's party (feature 23); null without one.
var party: WgPartyService:
	get:
		return _events().party if _events() != null else null
## The player as a trainer (feature 23); null without one.
var trainer: WgTrainerService:
	get:
		return _events().trainer if _events() != null else null
## The protagonists played in turn (feature 50); null without them.
var protagonists: WgProtagonistsService:
	get:
		return _events().protagonists if _events() != null else null
## Wildgrass, every service, for what has no word yet; null outside the
## game (in tests).
var engine: Node:
	get:
		var tree := Engine.get_main_loop() as SceneTree
		return tree.root.get_node_or_null(^"Wildgrass") if tree != null else null

var _events_ref: WeakRef
var _run_ref: WeakRef


## Ties the context to the events service and the list running it (none
## for a route's step). Called by the engine.
func bind(events: WgEventsService, run: _Run, event: WgEvent, kept: Dictionary) -> void:
	_events_ref = weakref(events)
	_run_ref = weakref(run) if run != null else null
	this = event
	memory = kept


## A character as commands name them: -1 the player, 0 this event, else an
## event of its map (the map shown for a common event); null if none.
func character(number: int) -> WgWalker:
	return _events().character(number, this) if _events() != null else null


## The first event, by number, of this event's map (the map shown for a
## common event) whose `title` is `title`, erased or not; null if none.
func event_titled(title: String) -> WgEvent:
	if _events() == null:
		return null
	var map: Node = this if this != null else _events().maps.current
	while map != null and not map is WgMap:
		map = map.get_parent()
	for event in _events().events_of(map as WgMap):
		if event.title == title:
			return event
	return null


## True if story flag `flag_name` is on (feature 7).
func flag(flag_name: StringName) -> bool:
	return _story().has(flag_name)


func set_flag(flag_name: StringName, on := true) -> void:
	if on:
		_story().set_flag(flag_name)
	else:
		_story().clear_flag(flag_name)


## Story value `value_name`, 0 if never set.
func value(value_name: StringName) -> Variant:
	return _story().value(value_name)


func set_value(value_name: StringName, new_value: Variant) -> void:
	_story().set_value(value_name, new_value)


## Local switch `letter` of this event, or of event `event` of `map` (empty:
## the map the list started on).
func local(letter: String, event := 0, map := &"") -> bool:
	var name := _local(letter, event, map)
	return not name.is_empty() and _story().has(name)


func set_local(letter: String, on := true, event := 0, map := &"") -> void:
	var name := _local(letter, event, map)
	if not name.is_empty():
		set_flag(name, on)


## Shows `text` (a text or a key) and waits until it is read.
func say(text: String) -> void:
	var dialogue: WgDialogueService = _events().dialogue
	if dialogue == null:
		_unsupported("messages (no dialogue)")
		return
	await _events().messages.map_shown(self)
	await dialogue.say(text, _events().message_options())


## Asks `question` with `choices`; returns the index of the one taken.
func ask(question: String, choices: Array) -> int:
	var dialogue: WgDialogueService = _events().dialogue
	if dialogue == null:
		_unsupported("messages (no dialogue)")
		return -1
	await _events().messages.map_shown(self)
	return int(await dialogue.ask(question, choices, _events().message_options()))


## Gives `count` of item `id`, received as any gift (`bag.receive`, its
## jingle); false if the bag cannot take them.
func give_item(id: StringName, count := 1) -> bool:
	var bag: WgBagService = _events().bag
	return bag != null and bool(bag.receive(id, count))


## Takes `count` of item `id`; false if the bag has fewer.
func take_item(id: StringName, count := 1) -> bool:
	var bag: WgBagService = _events().bag
	return bag != null and bool(bag.remove(id, count))


func has_item(id: StringName, at_least := 1) -> bool:
	var bag: WgBagService = _events().bag
	return bag != null and bool(bag.has(id, at_least))


func item_count(id: StringName) -> int:
	return int(_events().item_count(id))


## Puts `count` of item `id` in the PC, the bag not read nor changed; false,
## nothing stored, if the PC cannot take them (`WgPcService.add()`).
func store_item(id: StringName, count := 1) -> bool:
	var pc: WgPcService = _events().pc
	return pc != null and pc.add(id, count)


## How many of item `id` the PC holds.
func stored_count(id: StringName) -> int:
	var pc: WgPcService = _events().pc
	return pc.count(id) if pc != null else 0


## Makes a Pokémon of `species` at `level` (`options` as
## `Wildgrass.pokemon.make()`'s) and gives it to the party, else a box
## (`Wildgrass.party.receive`, feature 33), the Pokédex told; false if it
## cannot be made or the party and the boxes are full.
func give_pokemon(species: StringName, level: int, options := {}) -> bool:
	var maker: WgPokemonService = _events().pokemon
	var found := party
	if maker == null or found == null:
		_unsupported("Pokémon (no party)")
		return false
	var made: WgPokemon = maker.make(species, level, options)
	return made != null and found.receive(made)["where"] != &"none"


## The list's next message asks `choices` (texts or keys): `answered` is
## given the index taken. `cancel`: what cancelling answers, -1 not
## allowed. RPG Maker's way of preparing a choice the next message shows.
func next_message_asks(choices: Array, answered: Callable, cancel := -1) -> void:
	var run := _run()
	if run == null:
		_unsupported("choices outside a list")
		return
	run.prepare_choices(choices, answered, cancel)


## True if `watcher` (this event by default) sees the player within `reach`
## cells ahead, nothing between them; `side`: in a band that wide;
## `able_to_fight`: only a player with a Pokémon able to fight.
func sees_player(reach: int, side := 0, watcher: WgWalker = null, able_to_fight := false) -> bool:
	return bool(_events().sight.sees_player(_watcher(watcher), reach, side, able_to_fight))


## True if the player is on the line `direction` from `watcher` (this event
## by default), at most `reach` cells, whatever stands between.
func player_in_line(reach: int, direction: Vector2i, watcher: WgWalker = null) -> bool:
	return bool(_events().sight.player_in_line(_watcher(watcher), reach, direction))


## True if the player is at most `size.x` cells across and `size.y` along.
func player_in_rect(size: Vector2i, watcher: WgWalker = null) -> bool:
	return bool(_events().sight.player_in_rect(_watcher(watcher), size))


## True if the player's distance, squared, is at most `distance_squared`.
func player_in_circle(distance_squared: int, watcher: WgWalker = null) -> bool:
	return bool(_events().sight.player_in_circle(_watcher(watcher), distance_squared))


## Waits `seconds` of the game's time.
func wait(seconds: float) -> void:
	var clock: WgClockService = _events().clock
	var tree := Engine.get_main_loop() as SceneTree
	if clock == null or tree == null:
		return
	var until := int(clock.msec()) + roundi(seconds * 1000.0)
	while int(clock.msec()) < until:
		await tree.process_frame


## Takes the player to `cell` of `map` (empty: the map shown), facing
## `facing` (zero: as it faces), through RPG Maker's fade, to stand on
## `level` (-1: its own where a deck of that level is, else the ground);
## waits until it has arrived.
func transfer(
	map: StringName, cell: Vector2i, facing := Vector2i.ZERO, level := WgMapsService.KEEP_LEVEL
) -> void:
	await _events().maps.transfer(map, cell, facing, &"dissolve", DISSOLVE_SECONDS, level)


## Removes this event (or `event`) until its map is built again.
func erase(event: WgEvent = null) -> void:
	var erased := event if event != null else this
	if erased != null:
		_events().erase(erased)


## Removes this event (or `event`) for good: its map, built again, leaves
## it out too.
func erase_forever(event: WgEvent = null) -> void:
	var erased := event if event != null else this
	if erased != null:
		_events().erase_forever(erased)


## Runs common event `number` as soon as no list holds the player.
func start_common(number: int) -> void:
	_events().start_common(number)


## The list waits, once this script ends, until the routes imposed have
## ended, paths included: every one's (-2), or character `number`'s (as
## `character()` names it). Nothing in a route's step. In the middle of a
## script: `moves_ended()`.
func wait_for_moves(number := -2) -> void:
	var run := _run()
	if run != null:
		run.hold(_moves_of(number))


## Waits here, in the middle of the script, until the routes imposed have
## ended, paths included: every one's (-2), or character `number`'s, as
## `wait_for_moves()`. Returns at once when none runs, and in a route's
## step: it would wait for its own route.
func moves_ended(number := -2) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if _run() == null or tree == null:
		return
	var under_way := _moves_of(number)
	while under_way.call():
		await tree.process_frame


## The list waits, once this script ends, until character `number`'s sheet
## animation ends, unless it repeats for ever; every character's with -2.
## In a route's step, the character moving waits for its own instead.
func wait_for_sheet(number := 0) -> void:
	var run := _run()
	if run == null:
		if moving != null:
			moving.wait_for_sheet = true
		return
	if number == -2:
		var walkers: WgWalkersService = _events().walkers
		run.hold(
			func() -> bool:
				return (walkers.all() as Array).any(
					func(walker: WgWalker) -> bool: return walker.is_sheet_animation_ending()
				)
		)
		return
	var animated := character(number)
	if animated != null:
		run.hold(
			func() -> bool:
				return is_instance_valid(animated) and animated.is_sheet_animation_ending()
		)


## Shows `particle` (a `WgParticle`, or its id) over character `number`
## (as `character()` names it), as `Wildgrass.particles.show()`.
func show_particle(number: int, particle: Variant, options := {}) -> void:
	var particles: WgParticlesService = _events().particles
	var shown := character(number)
	if particles == null or shown == null:
		_unsupported("a particle over character %d (none)" % number)
		return
	particles.show(shown, particle, options)


## Says `text` once this script ends, the list waiting until it is read, as
## the reference's interpreter shows a script's messages; the script goes
## on meanwhile. `options` as `say()`'s in the dialogue (`values`,
## `speaker`…). Nothing in a route's step (logged).
func say_after(text: String, options := {}) -> void:
	var run := _run()
	if run == null:
		_unsupported("a message in a route's step")
		return
	run.said_after.append([text, options])


## The list waits `seconds` once this script ends (the reference's
## interpreter wait); nothing in a route's step.
func wait_after(seconds: float) -> void:
	var run := _run()
	if run != null:
		run.wait_left = seconds


## Calls `action` once this script ends, after its messages, the list
## waiting until it returns (awaited): a battle a word prepares, played
## after the script as the reference's. Nothing in a route's step (logged).
func do_after(action: Callable) -> void:
	var run := _run()
	if run == null:
		_unsupported("an action after a route's step")
		return
	run.done_after.append(action)


## Plays sound effect `sound_name`.
func play_effect(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
	var audio: WgAudioService = _events().audio
	if audio != null:
		audio.effect(sound_name, volume, pitch)


## Shows the Nuzlocke mode's graveyard (feature 33) and waits until it
## closes: at once with the mode off or nobody buried. Without screens,
## reported.
func show_graveyard() -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the graveyard (no screens)")
		return
	var screen := screens.open(&"graveyard")
	if screen != null and not screen.is_closed():
		await screen.closed


func _events() -> WgEventsService:
	return _events_ref.get_ref() as WgEventsService if _events_ref != null else null


func _story() -> WgStoryService:
	return _events().story


func _run() -> _Run:
	return _run_ref.get_ref() as _Run if _run_ref != null else null


## Answers true while a route imposed or a path runs: any (-2), or that of
## the character `number` names now.
func _moves_of(number: int) -> Callable:
	var events := _events()
	if number == -2:
		return func() -> bool: return bool(events.routes.any_forced_route())
	var moved := character(number)
	return func() -> bool: return is_instance_valid(moved) and bool(events.routes.is_forced(moved))


func _watcher(watcher: WgWalker) -> WgWalker:
	return watcher if watcher != null else this


func _local(letter: String, event: int, map: StringName) -> StringName:
	var run := _run()
	if run != null:
		return run.local_switch(letter, event, map)
	if this != null and event <= 0 and map.is_empty():
		return _story().local(this, StringName(letter))
	return &""


func _unsupported(what: String) -> void:
	_events().report_unsupported(what)
