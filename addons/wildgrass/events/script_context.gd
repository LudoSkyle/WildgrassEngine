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
		return _events().get(&"maps").get(&"traveller") as WgWalker if _events() != null else null
## The player's party (feature 23); null without one.
var party: Object:
	get:
		return _events().get(&"party") if _events() != null else null
## The player as a trainer (feature 23); null without one.
var trainer: Object:
	get:
		return _events().get(&"trainer") if _events() != null else null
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
func bind(events: Object, run: RefCounted, event: WgEvent, kept: Dictionary) -> void:
	_events_ref = weakref(events)
	_run_ref = weakref(run) if run != null else null
	this = event
	memory = kept


## A character as commands name them: -1 the player, 0 this event, else an
## event of its map (the map shown for a common event); null if none.
func character(number: int) -> WgWalker:
	return _events().call(&"character", number, this) if _events() != null else null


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
	var dialogue: Object = _events().get(&"dialogue")
	if dialogue == null:
		_unsupported("messages (no dialogue)")
		return
	await dialogue.call(&"say", text, _events().call(&"message_options"))


## Asks `question` with `choices`; returns the index of the one taken.
func ask(question: String, choices: Array) -> int:
	var dialogue: Object = _events().get(&"dialogue")
	if dialogue == null:
		_unsupported("messages (no dialogue)")
		return -1
	return int(await dialogue.call(&"ask", question, choices, _events().call(&"message_options")))


## Gives `count` of item `id`; false if the bag cannot take them.
func give_item(id: StringName, count := 1) -> bool:
	var bag: Object = _events().get(&"bag")
	return bag != null and bool(bag.call(&"add", id, count))


## Takes `count` of item `id`; false if the bag has fewer.
func take_item(id: StringName, count := 1) -> bool:
	var bag: Object = _events().get(&"bag")
	return bag != null and bool(bag.call(&"remove", id, count))


func has_item(id: StringName, at_least := 1) -> bool:
	var bag: Object = _events().get(&"bag")
	return bag != null and bool(bag.call(&"has", id, at_least))


func item_count(id: StringName) -> int:
	return int(_events().call(&"item_count", id))


## Makes a Pokémon of `species` at `level` (`options` as
## `Wildgrass.pokemon.make()`'s) and adds it to the party, the Pokédex told;
## false if it cannot be made or the party is full.
func give_pokemon(species: StringName, level: int, options := {}) -> bool:
	var maker: Object = _events().get(&"pokemon")
	var found: Object = party
	if maker == null or found == null:
		_unsupported("Pokémon (no party)")
		return false
	var made: WgPokemon = maker.call(&"make", species, level, options)
	return made != null and bool(found.call(&"add", made))


## The list's next message asks `choices` (texts or keys): `answered` is
## given the index taken. `cancel`: what cancelling answers, -1 not
## allowed. RPG Maker's way of preparing a choice the next message shows.
func next_message_asks(choices: Array, answered: Callable, cancel := -1) -> void:
	var run := _run()
	if run == null:
		_unsupported("choices outside a list")
		return
	run.call(&"prepare_choices", choices, answered, cancel)


## True if `watcher` (this event by default) sees the player within `reach`
## cells ahead, nothing between them; `side`: in a band that wide.
func sees_player(reach: int, side := 0, watcher: WgWalker = null) -> bool:
	return bool(_events().call(&"sees_player", _watcher(watcher), reach, side))


## True if the player is on the line `direction` from `watcher` (this event
## by default), at most `reach` cells, whatever stands between.
func player_in_line(reach: int, direction: Vector2i, watcher: WgWalker = null) -> bool:
	return bool(_events().call(&"player_in_line", _watcher(watcher), reach, direction))


## True if the player is at most `size.x` cells across and `size.y` along.
func player_in_rect(size: Vector2i, watcher: WgWalker = null) -> bool:
	return bool(_events().call(&"player_in_rect", _watcher(watcher), size))


## True if the player's distance, squared, is at most `distance_squared`.
func player_in_circle(distance_squared: int, watcher: WgWalker = null) -> bool:
	return bool(_events().call(&"player_in_circle", _watcher(watcher), distance_squared))


## Waits `seconds` of the game's time.
func wait(seconds: float) -> void:
	var clock: Object = _events().get(&"clock")
	var tree := Engine.get_main_loop() as SceneTree
	if clock == null or tree == null:
		return
	var until := int(clock.call(&"msec")) + roundi(seconds * 1000.0)
	while int(clock.call(&"msec")) < until:
		await tree.process_frame


## Takes the player to `cell` of `map` (empty: the map shown), facing
## `facing` (zero: as it faces), through RPG Maker's fade; waits until it
## has arrived.
func transfer(map: StringName, cell: Vector2i, facing := Vector2i.ZERO) -> void:
	await _events().get(&"maps").call(&"transfer", map, cell, facing, &"dissolve", DISSOLVE_SECONDS)


## Removes this event (or `event`) until its map is built again.
func erase(event: WgEvent = null) -> void:
	var erased := event if event != null else this
	if erased != null:
		_events().call(&"erase", erased)


## Removes this event (or `event`) for good: its map, built again, leaves
## it out too.
func erase_forever(event: WgEvent = null) -> void:
	var erased := event if event != null else this
	if erased != null:
		_events().call(&"erase_forever", erased)


## Runs common event `number` as soon as no list holds the player.
func start_common(number: int) -> void:
	_events().call(&"start_common", number)


## The list waits, once this script ends, until the routes imposed have
## ended, paths included: every one's (-2), or character `number`'s (as
## `character()` names it). Nothing in a route's step.
func wait_for_moves(number := -2) -> void:
	var run := _run()
	if run == null:
		return
	var events := _events()
	if number == -2:
		run.call(&"hold", func() -> bool: return bool(events.call(&"any_forced_route")))
		return
	var moved := character(number)
	if moved != null:
		run.call(&"hold", func() -> bool: return is_instance_valid(moved) and bool(events.call(&"is_forced", moved)))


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
		var walkers: Object = _events().get(&"walkers")
		run.call(&"hold", func() -> bool: return (walkers.call(&"all") as Array).any(func(walker: WgWalker) -> bool: return walker.is_sheet_animation_ending()))
		return
	var animated := character(number)
	if animated != null:
		run.call(&"hold", func() -> bool: return is_instance_valid(animated) and animated.is_sheet_animation_ending())


## Shows `particle` (a `WgParticle`, or its id) over character `number`
## (as `character()` names it), as `Wildgrass.particles.show()`.
func show_particle(number: int, particle: Variant, options := {}) -> void:
	var particles: Object = _events().get(&"particles")
	var shown := character(number)
	if particles == null or shown == null:
		_unsupported("a particle over character %d (none)" % number)
		return
	particles.call(&"show", shown, particle, options)


## Says `text` once this script ends, the list waiting until it is read, as
## the reference's interpreter shows a script's messages; the script goes
## on meanwhile. `options` as `say()`'s in the dialogue (`values`,
## `speaker`…). Nothing in a route's step (logged).
func say_after(text: String, options := {}) -> void:
	var run := _run()
	if run == null:
		_unsupported("a message in a route's step")
		return
	(run.get(&"said_after") as Array).append([text, options])


## The list waits `seconds` once this script ends (the reference's
## interpreter wait); nothing in a route's step.
func wait_after(seconds: float) -> void:
	var run := _run()
	if run != null:
		run.set(&"wait_left", seconds)


## Plays sound effect `sound_name`.
func play_effect(sound_name: StringName, volume := 1.0, pitch := 1.0) -> void:
	var audio: Object = _events().get(&"audio")
	if audio != null:
		audio.call(&"effect", sound_name, volume, pitch)


func _events() -> Object:
	return _events_ref.get_ref() if _events_ref != null else null


func _story() -> Object:
	return _events().get(&"story")


func _run() -> Object:
	return _run_ref.get_ref() if _run_ref != null else null


func _watcher(watcher: WgWalker) -> WgWalker:
	return watcher if watcher != null else this


func _local(letter: String, event: int, map: StringName) -> StringName:
	var run := _run()
	if run != null:
		return run.call(&"local_switch", letter, event, map)
	if this != null and event <= 0 and map.is_empty():
		return _story().local(this, StringName(letter))
	return &""


func _unsupported(what: String) -> void:
	_events().call(&"report_unsupported", what)
