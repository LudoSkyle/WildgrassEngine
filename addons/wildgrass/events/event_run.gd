# gdlint: disable=max-public-methods
# What every command calls on the list running it: one object, as the
# reference's interpreter is.
## A list of commands running (feature 21): where it is, what it waits for,
## the branches taken. The events service owns it and advances it each
## frame, so it goes on after its event's map is freed by a warp.
extends RefCounted

const _Story := preload("res://addons/wildgrass/story/story.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Run := preload("res://addons/wildgrass/events/event_run.gd")
const _Flow := preload("res://addons/wildgrass/events/event_flow.gd")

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
## What a script asked to do once it ends, after its messages, each awaited
## in turn: a battle its words prepared, as the reference's interpreter
## gives the hand back before the battle starts.
var done_after: Array[Callable] = []
## How the last battle it started ended (`won`, `lost`, `fled`, `caught`,
## `blown_away`, `foe_fled`): its branches read it. Empty: none played.
var battle_result: StringName = &""
## The list of a common event it called, running first.
var child: _Run
var depth := 0
## Where the list goes next: its blocks, loops, labels and calls.
var flow: _Flow

## The services commands use. The events service, held weakly: it holds
## its runs.
var events: WgEventsService:
	get:
		return _events.get_ref() as WgEventsService if _events != null else null
var story: _Story
var log: _Log

var _running := false
## Numbers each wait for a message: one cut short never ends a later one.
var _wait_number := 0
## The map shown when it started: on another map, it forgets its event.
var _started_on: WgMap
## The id of its event's map, else of the map shown, when it started: the
## map whose events it names by number for their local switches.
var _map_id: StringName
## Its scripts' memory (feature 22): what one leaves for the next.
var _memory: Dictionary = {}
## Choices a script prepared for the next message: `choices`, `answered`,
## `cancel`; empty: none.
var _prepared: Dictionary = {}
var _map: WgMap

var _events: WeakRef


func _init(service: WgEventsService, run_depth := 0) -> void:
	_events = weakref(service)
	story = service.story
	log = service.log
	depth = run_depth
	flow = _Flow.new(self)


## Starts `commands`, for `by` (an event, or null).
func setup(commands: Array[WgEventCommand], by: WgEvent) -> void:
	list = commands
	index = 0
	event = by
	_map = _map_of(by)
	_started_on = events.maps.current
	var maps: WgMapsService = events.maps
	_map_id = maps.id_of(_map) if _map != null else &""
	if _map_id.is_empty():
		_map_id = maps.current_id
	wait_left = 0.0
	said_after.clear()
	done_after.clear()
	battle_result = &""
	waiting = false
	holds.clear()
	child = null
	flow.clear()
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
		if not is_instance_valid(event) or events.maps.current != _started_on:
			event = null
		if _waits(delta):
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
	events.lists.run_finished(self)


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
	return events.character(number, event)


## Takes the player to `cell` of `map` (empty: the map shown), facing
## `direction` (zero: as it faces), through `transition` for `seconds`, to
## stand on `level`; the list waits until it has arrived.
func transfer(
	map: StringName,
	cell: Vector2i,
	direction: Vector2i,
	transition: StringName,
	seconds: float,
	level := WgMapsService.KEEP_LEVEL
) -> void:
	var mine := _start_wait()
	await events.maps.transfer(map, cell, direction, transition, seconds, level)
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
		var dialogue: WgDialogueService = events.dialogue
		if dialogue == null:
			_unsupported("messages (no dialogue)")
			break
		var options: Dictionary = events.message_options()
		options.merge(said[1], true)
		await events.messages.map_shown()
		await dialogue.say(said[0], options)
	# Then what it asked to do; none once the list ended (a battle lost that
	# sent the player back).
	while not done_after.is_empty() and is_running():
		var action: Callable = done_after.pop_front()
		mine = _start_wait()
		await action.call()
	done_after.clear()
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
	return _answer_of(answer, "at once")


## Branches on `source`, a branch's script condition, turned over if
## `negate`: at once if it answers at once, true (the run goes on). One that
## waits (opens a screen, asks a question) holds the list, as the
## reference's interpreter waits for a condition's answer: false, the list
## branching once it answers, the condition run once. Ended or set up again
## meanwhile, nothing branches.
func branch_on_script(source: String, negate: bool) -> bool:
	var made := _script(source, true)
	if made == null:
		return flow.branch(negate)
	var answer: Variant = made.call(&"check")
	if answer is Object and (answer as Object).is_class("GDScriptFunctionState"):
		_branch_once_answered(made, answer, negate)
		return false
	return flow.branch(_answer_of(answer) != negate)


## The list waiting at the branch, its answer once it comes; none if the
## list ended or was set up again meanwhile. `made` is held while it waits:
## its condition runs on it.
func _branch_once_answered(made: WgScriptContext, asked: Object, negate: bool) -> void:
	var mine := _start_wait()
	var answer: Variant = await asked
	made = null
	if mine != _wait_number or not _running:
		return
	flow.branch(_answer_of(answer) != negate)
	index += 1
	_end_wait(mine)


## `answer` if true or false; else false, logged.
func _answer_of(answer: Variant, when := "") -> bool:
	if answer is bool:
		return answer
	log.error(
		&"events",
		(
			"%s: a script condition answers %s, not true or false%s"
			% [_place(), type_string(typeof(answer)), " " + when if not when.is_empty() else ""]
		)
	)
	return false


## Advances what the list waits for, in turn: the common event it called,
## a message or a walk, what a script asked it to hold for, its seconds to
## wait. True while one still holds it.
func _waits(delta: float) -> bool:
	if child != null:
		child.advance(delta)
		if child.is_running():
			return true
		child = null
	if waiting:
		return true
	if not holds.is_empty():
		holds = holds.filter(
			func(until: Callable) -> bool: return until.is_valid() and bool(until.call())
		)
		if not holds.is_empty():
			return true
	if wait_left > 0.0:
		wait_left -= delta
		return true
	return false


func _script(source: String, condition: bool) -> WgScriptContext:
	return events.scripts.make(source, condition, _place(), events, self, event, _memory)


## Where the list is, for the log: its map, its event and page, its command.
func _place() -> String:
	var where := (
		"%s %s page %d" % [_map_id, event.name, event.pages.find(event.page) + 1]
		if event != null
		else "%s a common event" % _map_id
	)
	return "%s, command %d" % [where, index + 1]


## True while a message or a question is under way, this list's or another's.
func message_busy() -> bool:
	var dialogue: WgDialogueService = events.dialogue
	return dialogue != null and bool(dialogue.is_busy())


## True once a message may show: none under way, the map shown (a scene
## started as the player arrives, the screen still covered, waits to speak).
func may_speak() -> bool:
	return not message_busy() and not events.maps.is_changing


## Says `text`; the list waits until it is read.
func say(text: String) -> void:
	var dialogue: WgDialogueService = events.dialogue
	if dialogue == null:
		_unsupported("messages (no dialogue)")
		return
	var mine := _start_wait()
	await dialogue.say(text, events.message_options())
	_end_wait(mine)


## A battle the list waits for (feature 33): against the trainer `rules`
## names (`trainer`, an id or a trainer described by hand; `can_lose`,
## `music`: step 7; `with`, a second trainer's id fighting beside it,
## `ally`, one beside the player: step 8; `max_level`: step 11),
## else the wild
## Pokémon a tool brought out (feature 31; `can_flee`, `can_lose`), nothing
## if none waits. A trainer's battle's result (`won`, `lost`); &"" if none
## was played, and for a wild one. Either's result is kept in
## `battle_result`. A battle lost that sent the player back ends the list,
## the main one or a parallel one.
func meet(rules := {}) -> StringName:
	var defeats := events.sent_back
	var result := &""
	battle_result = &""
	var battles: WgBattlesService = events.battles
	var record := func(how: StringName) -> void: battle_result = how
	if battles != null:
		battles.ended.connect(record)
	if rules.has("trainer"):
		if battles == null:
			_unsupported("a trainer battle (no battles)")
			return &""
		var mine := _start_wait()
		result = await battles.start_trainer(rules["trainer"], rules)
		_end_wait(mine)
	else:
		var wild := events.encounters
		var pokemon := wild.take_pending() if wild != null else {}
		if wild == null:
			_unsupported("a wild battle (no encounters)")
		elif not pokemon.is_empty():
			pokemon.merge(rules, true)
			var mine := _start_wait()
			await wild.meet(pokemon)
			_end_wait(mine)
	if battles != null:
		battles.ended.disconnect(record)
	if events.sent_back != defeats and is_running():
		finish()
	return result


## RPG Maker's name input for the player (feature 24): the naming screen,
## starting with the trainer's name, at most `letters` letters, the
## player's sheet beside it; the name confirmed is the trainer's. The list
## waits until it closes.
func name_player(letters: int) -> void:
	var walkers: WgWalkersService = events.walkers
	var screens: WgScreensService = walkers.screens if walkers != null else null
	var trainer: WgTrainerService = events.trainer
	if screens == null or trainer == null:
		_unsupported("naming the player (no screens or trainer)")
		return
	var player := events.maps.traveller as WgWalker
	var sprite := (
		player.get_node_or_null(player.sprite) as WgCharacterSprite if player != null else null
	)
	# The player's own question, as the reference's.
	var question := (
		str(events.texts.label("wg.naming.player"))
		if events.texts != null
		else tr("wg.naming.player")
	)
	var asked := {
		"name": str(trainer.name),
		"max": letters,
		"character": sprite.sheet if sprite != null else null,
		"phrase": question,
	}
	_ask_name(asked, func(chosen: String) -> void: trainer.name = chosen)


## Asks the name `command` keeps in its story value, as `name_player()`.
func name_someone(command: WgEventNameInput) -> void:
	if events.walkers == null or events.walkers.screens == null:
		_unsupported("naming someone (no screens)")
		return
	var story := events.story
	var first := command.first
	if story.has_value(command.value):
		first = str(story.value(command.value))
	var asked := {"name": first, "max": command.letters, "character": command.sheet}
	_ask_name(asked, func(chosen: String) -> void: story.set_value(command.value, chosen))


## Opens the naming screen with `asked`, the list waiting; `keep` is given
## the name confirmed.
func _ask_name(asked: Dictionary, keep: Callable) -> void:
	var mine := _start_wait()
	var screen := events.walkers.screens.open(&"naming", asked) as WgNamingScreen
	if screen == null:
		_end_wait(mine)
		return
	if not screen.is_closed():
		await screen.closed
	keep.call(screen.result)
	_end_wait(mine)


## Asks `question` and `choices`; the answer is kept for the `WgEventWhen`
## at `at`. `cancel_answer`: what cancel answers, -1 nothing.
func ask(question: String, choices: Array[String], cancel_answer: int, at: int) -> void:
	var answer: Variant = await _ask(question, choices, cancel_answer)
	if answer != null:
		flow.record_answer(at, answer)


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
	var dialogue: WgDialogueService = events.dialogue
	if dialogue == null:
		_unsupported("messages (no dialogue)")
		return null
	var options: Dictionary = events.message_options()
	options["cancel"] = cancel_answer if cancel_answer < choices.size() else choices.size()
	var mine := _start_wait()
	var answer := int(await dialogue.ask(question, choices, options))
	if answer == choices.size():
		answer = cancel_answer
	var kept: Variant = answer if mine == _wait_number else null
	_end_wait(mine)
	return kept


## Asks a number from 0 to `top` into variable `variable`.
func ask_number(question: String, variable: int, top: int) -> void:
	var dialogue: WgDialogueService = events.dialogue
	if dialogue == null:
		_unsupported("messages (no dialogue)")
		return
	var options: Dictionary = events.message_options()
	options.merge({"min": 0, "max": top, "default": 0, "can_cancel": false})
	var mine := _start_wait()
	var number: Variant = await dialogue.ask_number(question, options)
	if mine == _wait_number and number != null:
		story.set_value(StringName("variable_%d" % variable), int(number))
	_end_wait(mine)


func _start_wait() -> int:
	_wait_number += 1
	waiting = true
	return _wait_number


func _end_wait(mine: int) -> void:
	if mine == _wait_number:
		waiting = false


## A command the engine cannot run yet: logged once.
func _unsupported(what: String) -> void:
	events.report_unsupported(what)


static func _map_of(node: Node) -> WgMap:
	var at := node
	while at != null and not at is WgMap:
		at = at.get_parent()
	return at as WgMap
