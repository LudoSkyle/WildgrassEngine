## A list of commands running (feature 21): where it is, what it waits for,
## the branches taken. The events service owns it and advances it each
## frame, so it goes on after its event's map is freed by a warp.
extends RefCounted

const _Story := preload("res://addons/wildgrass/story/story.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")

## Commands run in one frame at most before the run gives the frame back:
## a loop that never waits cannot hold the game.
const MAX_COMMANDS := 100
## Common events calling each other deeper than this: the call is refused.
const MAX_DEPTH := 100

var list: Array[WgEventCommand] = []
var index := 0
## The event running it, or null (a common event; its map left).
var event: WgEvent
## Seconds still to wait.
var wait_left := 0.0
## Set while the run waits for something to end (a message, a walk).
var waiting := false
## What it waits for once its script ends (`hold()`): callables answering
## true while it waits.
var holds: Array[Callable] = []
## Messages a script asked to be said once it ends: each [text, options].
var said_after: Array[Array] = []
## The list of a common event it called, running first.
var child: RefCounted
var depth := 0

## The services commands use. The events service, held weakly: it holds
## its runs.
var events: Object:
	get:
		return _events.get_ref() if _events != null else null
var story: _Story
var log: _Log

var _running := false
## The answer of the last choice at each indent.
var _answers: Dictionary[int, int] = {}
## Numbers each wait for a message: one cut short never ends a later one.
var _wait_number := 0
## The map shown when it started: on another map, it forgets its event.
var _started_on: WgMap
## The id of its event's map, else of the map shown, when it started: the
## map whose events it names by number for their local switches.
var _map_id: StringName
## The result of the last condition at each indent.
var _branches: Dictionary[int, bool] = {}
## Its scripts' memory (feature 22): what one leaves for the next.
var _memory: Dictionary = {}
## Choices a script prepared for the next message: `choices`, `answered`,
## `cancel`; empty: none.
var _prepared: Dictionary = {}
var _map: WgMap


var _events: WeakRef


func _init(service: Object, run_depth := 0) -> void:
	_events = weakref(service)
	story = service.get(&"story")
	log = service.get(&"log")
	depth = run_depth


## Starts `commands`, for `by` (an event, or null).
func setup(commands: Array[WgEventCommand], by: WgEvent) -> void:
	list = commands
	index = 0
	event = by
	_map = _map_of(by)
	_started_on = events.get(&"maps").get(&"current")
	var maps: Object = events.get(&"maps")
	_map_id = maps.call(&"id_of", _map) if _map != null else &""
	if _map_id.is_empty():
		_map_id = maps.get(&"current_id")
	wait_left = 0.0
	said_after.clear()
	waiting = false
	holds.clear()
	child = null
	_branches.clear()
	_answers.clear()
	_memory = {}
	_wait_number += 1
	_running = true


func is_running() -> bool:
	return _running


## Runs commands until one waits, the list ends, or MAX_COMMANDS ran.
func advance(delta: float) -> void:
	for _count in MAX_COMMANDS:
		if not _running:
			return
		# A freed event compares equal to null: only is_instance_valid() tells.
		if not is_instance_valid(event) or events.get(&"maps").get(&"current") != _started_on:
			event = null
		if child != null:
			child.call(&"advance", delta)
			if child.call(&"is_running"):
				return
			child = null
		if waiting:
			return
		if not holds.is_empty():
			holds = holds.filter(func(until: Callable) -> bool: return until.is_valid() and bool(until.call()))
			if not holds.is_empty():
				return
		if wait_left > 0.0:
			wait_left -= delta
			return
		if index >= list.size():
			finish()
			return
		var command := list[index]
		if command == null or command.run(self):
			index += 1
		else:
			return


## Ends the list.
func finish() -> void:
	_running = false
	list = []
	events.call(&"run_finished", self)


## Skips the block after the command at `index`: up to the next command at
## its indent.
func skip_block() -> void:
	var at := list[index].indent
	while index + 1 < list.size() and list[index + 1].indent != at:
		index += 1


## Records the condition at this indent; true goes into its block, false
## skips it. Returns true (the run goes on).
func branch(result: bool) -> bool:
	var at := list[index].indent
	_branches[at] = result
	if result:
		_branches.erase(at)
	else:
		skip_block()
	return true


## An else: runs its block when the condition before it failed.
func take_branch(want: bool) -> bool:
	var at := list[index].indent
	if _branches.get(at, not want) == want:
		_branches.erase(at)
		return true
	skip_block()
	return true


## Goes back to the loop's start at `at` (the command before its body).
func back_to_loop(at: int) -> void:
	while index > 0:
		index -= 1
		if list[index].indent == at:
			return


## Leaves the loop holding the command at `at`: on to its repeat.
func leave_loop(at: int) -> void:
	var look := index
	while look + 1 < list.size():
		look += 1
		if list[look] is WgEventRepeat and list[look].indent < at:
			index = look
			return
	index = list.size()


func jump_to(label: String) -> void:
	for look in list.size():
		if list[look] is WgEventLabel and (list[look] as WgEventLabel).label == label:
			index = look
			return


func call_common(number: int) -> void:
	if depth >= MAX_DEPTH:
		log.error(&"events", "common event %d: calls nested deeper than %d" % [number, MAX_DEPTH])
		return
	var common: WgCommonEvent = events.call(&"common_event", number)
	if common == null:
		return
	child = (get_script() as GDScript).new(events, depth + 1)
	child.call(&"setup", common.commands, event)


func erase_event() -> void:
	if event != null:
		events.call(&"erase", event)


## The flag of local switch `letter` of event `number` of map `map`: 0 the
## event running the list, an empty map the one it started on. Empty if
## there is none (no event).
func local_switch(letter: String, number := 0, map := &"") -> StringName:
	if map.is_empty() and (number <= 0 or (event != null and number == event.event_id)):
		return story.local(event, StringName(letter)) if event != null else &""
	var own := number if number > 0 else (event.event_id if event != null else 0)
	var map_id := map if not map.is_empty() else _map_id
	if own <= 0 or map_id.is_empty():
		return &""
	return _Story.local_on(map_id, WgEvent.local_place_of(own), StringName(letter))


## Turns local switch `letter` of event `number` of map `map` on or off (see
## `local_switch()`).
func set_local_switch(letter: String, on: bool, number := 0, map := &"") -> void:
	var flag := local_switch(letter, number, map)
	if flag.is_empty():
		return
	if on:
		story.set_flag(flag)
	else:
		story.clear_flag(flag)


## The character a command names: -1 the player, 0 the event running the
## list, else the event of that number on its map (the map shown, for a
## common event). Null if none.
func character(number: int) -> WgWalker:
	return events.call(&"character", number, event)


## Takes the player to `cell` of `map` (empty: the map shown), facing
## `direction` (zero: as it faces), through `transition` for `seconds`; the
## list waits until it has arrived.
func transfer(map: StringName, cell: Vector2i, direction: Vector2i, transition: StringName, seconds: float) -> void:
	var mine := _start_wait()
	await events.get(&"maps").call(&"transfer", map, cell, direction, transition, seconds)
	_end_wait(mine)


## Runs `source`, a script (feature 22); the list waits until it ends. One
## that does not compile is skipped.
func run_script(source: String) -> void:
	var made := _script(source, false)
	if made == null:
		return
	var mine := _start_wait()
	await made.call(&"run")
	# What it asked to be said once it ends, as the reference's interpreter
	# shows a script's messages after it.
	while not said_after.is_empty():
		var said: Array = said_after.pop_front()
		var dialogue: Object = events.get(&"dialogue")
		if dialogue == null:
			unsupported("messages (no dialogue)")
			break
		var options: Dictionary = events.call(&"message_options")
		options.merge(said[1], true)
		await dialogue.call(&"say", said[0], options)
	_end_wait(mine)


## The list waits, from the end of the command running, while `until`
## answers true: a script asking it to wait for a character, as the
## reference's interpreter flags.
func hold(until: Callable) -> void:
	holds.append(until)


## True if `source`, a script's expression, is: false if it does not
## compile, waits, or answers something else than true or false (logged).
func check_script(source: String) -> bool:
	var made := _script(source, true)
	if made == null:
		return false
	var answer: Variant = made.call(&"check")
	if answer is bool:
		return answer
	log.error(&"events", "%s: a script condition answers %s, not true or false at once" % [_place(), type_string(typeof(answer))])
	return false


func _script(source: String, condition: bool) -> WgScriptContext:
	var scripts: Object = events.get(&"scripts")
	return scripts.call(&"make", source, condition, _place(), events, self, event, _memory) as WgScriptContext


## Where the list is, for the log: its map, its event and page, its command.
func _place() -> String:
	var where := "%s %s page %d" % [_map_id, event.name, event.pages.find(event.page) + 1] if event != null else "%s a common event" % _map_id
	return "%s, command %d" % [where, index + 1]


## True while a message or a question is under way, this list's or another's.
func message_busy() -> bool:
	var dialogue: Object = events.get(&"dialogue")
	return dialogue != null and bool(dialogue.call(&"is_busy"))


## Says `text`; the list waits until it is read.
func say(text: String) -> void:
	var dialogue: Object = events.get(&"dialogue")
	if dialogue == null:
		unsupported("messages (no dialogue)")
		return
	var mine := _start_wait()
	await dialogue.call(&"say", text, events.call(&"message_options"))
	_end_wait(mine)


## RPG Maker's name input for the player (feature 24): the naming screen,
## starting with the trainer's name, at most `letters` letters, the
## player's sheet beside it; the name confirmed is the trainer's. The list
## waits until it closes.
## The wild Pokémon a tool brought out comes out (feature 31), the list
## waiting until it is over; nothing if none waits. `rules` go with it to
## the battle (`can_flee`, `can_lose`).
func meet_wild(rules := {}) -> void:
	var wild: Object = events.get(&"encounters")
	if wild == null:
		unsupported("a wild battle (no encounters)")
		return
	var pokemon: Dictionary = wild.call(&"take_pending")
	if pokemon.is_empty():
		return
	pokemon.merge(rules, true)
	var mine := _start_wait()
	await wild.call(&"meet", pokemon)
	_end_wait(mine)


func name_player(letters: int) -> void:
	var walkers: Object = events.get(&"walkers")
	var screens: Object = walkers.get(&"screens") if walkers != null else null
	var trainer: Object = events.get(&"trainer")
	if screens == null or trainer == null:
		unsupported("naming the player (no screens or trainer)")
		return
	var player := events.get(&"maps").get(&"traveller") as WgWalker
	var sprite := player.get_node_or_null(player.sprite) as WgCharacterSprite if player != null else null
	var mine := _start_wait()
	var screen: WgScreen = screens.call(&"open", &"naming", {
		"name": str(trainer.get(&"name")), "max": letters, "character": sprite.sheet if sprite != null else null, "texts": events.get(&"texts"),
	})
	if screen == null:
		_end_wait(mine)
		return
	if not screen.is_closed():
		await screen.closed
	trainer.set(&"name", str(screen.get(&"result")))
	_end_wait(mine)


## Asks `question` and `choices`; the answer is kept for the `WgEventWhen`
## at `at`. `cancel_answer`: what cancel answers, -1 nothing.
func ask(question: String, choices: Array[String], cancel_answer: int, at: int) -> void:
	var answer: Variant = await _ask(question, choices, cancel_answer)
	if answer != null:
		_answers[at] = answer


## Makes the next message ask `choices` (texts or keys), `answered` given
## the index taken; `cancel`: what cancelling answers, -1 not allowed.
func prepare_choices(choices: Array, answered: Callable, cancel: int) -> void:
	var texts: Array[String] = []
	for choice: Variant in choices:
		texts.append(str(choice))
	_prepared = {"choices": texts, "answered": answered, "cancel": cancel}


## True if a script prepared choices for the next message.
func has_prepared_choices() -> bool:
	return not _prepared.is_empty()


## Asks `question` with the choices a script prepared.
func ask_prepared(question: String) -> void:
	var prepared := _prepared
	_prepared = {}
	var answer: Variant = await _ask(question, prepared["choices"], prepared["cancel"])
	if answer != null:
		(prepared["answered"] as Callable).call(answer)


## Asks; the answer (`cancel_answer` on cancel), or null without a
## dialogue or if the wait was cut short.
func _ask(question: String, choices: Array[String], cancel_answer: int) -> Variant:
	var dialogue: Object = events.get(&"dialogue")
	if dialogue == null:
		unsupported("messages (no dialogue)")
		return null
	var options: Dictionary = events.call(&"message_options")
	options["cancel"] = cancel_answer if cancel_answer < choices.size() else choices.size()
	var mine := _start_wait()
	var answer := int(await dialogue.call(&"ask", question, choices, options))
	if answer == choices.size():
		answer = cancel_answer
	var kept: Variant = answer if mine == _wait_number else null
	_end_wait(mine)
	return kept


## Asks a number from 0 to `top` into variable `variable`.
func ask_number(question: String, variable: int, top: int) -> void:
	var dialogue: Object = events.get(&"dialogue")
	if dialogue == null:
		unsupported("messages (no dialogue)")
		return
	var options: Dictionary = events.call(&"message_options")
	options.merge({"min": 0, "max": top, "default": 0, "can_cancel": false})
	var mine := _start_wait()
	var number: Variant = await dialogue.call(&"ask_number", question, options)
	if mine == _wait_number and number != null:
		story.set_value(StringName("variable_%d" % variable), int(number))
	_end_wait(mine)


## A `WgEventWhen` for `answer`: runs its block when the choice before it at
## its indent answered it, else skips it.
func take_answer(answer: int) -> bool:
	var at := list[index].indent
	if _answers.get(at, -1) == answer:
		_answers.erase(at)
		return true
	skip_block()
	return true


func _start_wait() -> int:
	_wait_number += 1
	waiting = true
	return _wait_number


func _end_wait(mine: int) -> void:
	if mine == _wait_number:
		waiting = false


## A command the engine cannot run yet: logged once.
func unsupported(what: String) -> void:
	events.call(&"report_unsupported", what)


static func _map_of(node: Node) -> WgMap:
	var at := node
	while at != null and not at is WgMap:
		at = at.get_parent()
	return at as WgMap
