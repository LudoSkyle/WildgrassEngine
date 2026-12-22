## Studio's words for events' scripts about events themselves: the one the
## player faces calling a common event, the events' own variables and timed
## events, the clock's tone, and the trainers' data. The script context
## extends it, its own file being full. The Studio layer's; nothing of the
## engine depends on it.
extends "res://addons/wildgrass/studio/studio_battle_words.gd"

const _StudioClock := preload("res://addons/wildgrass/studio/studio_clock.gd")
const _StudioTrainerData := preload("res://addons/wildgrass/studio/studio_trainer_data.gd")
## A local variable's true and false, as the story keeps them: a value is
## a number or a text.
const TRUE_KEPT := "studio:true"
const FALSE_KEPT := "studio:false"


## True if the event on the cell the player faces, at its height, starts by
## calling common event `common`, past its comments and its switches and
## variables set (`front_event_calling`). A list running for no event (a
## common event the party menu started) then runs for that one: its next
## commands erase it, animate it, turn its local switches.
func front_event_calling(common: int) -> bool:
	var faced := _faced_event()
	if faced == null:
		return false
	var run := _run()
	if this == null and run != null and run.event == null:
		run.event = faced
		this = faced
	return _calls_first(faced, common)


## True if event `event_id` of the map starts by calling common event
## `common`, past its comments and its switches and variables set, as the
## reference's `event_calling`: common event 3 asks so whether the nurse
## stands there (feature 33).
func event_calling(common: int, event_id: int) -> bool:
	var event := character(event_id) as WgEvent
	return event != null and event.page != null and _calls_first(event, common)


## Studio's local variable of an event, kept by the story and saved with
## the game (`get_local_variable`, `$game_self_variables`): 0 until set.
## Its forms, as Studio's: `(name)`, `(name, operation, value)` for this
## event; `(event_id, name, …)` for an event of this map; `(map_id,
## event_id, name, …)` for one of the map numbered `map_id`. The
## operation, done first, changes it: `&"set"`, `&"del"`, `&"add"`,
## `&"sub"`, `&"mul"`, `&"div"`, `&"mod"`, `&"count"` (one more),
## `&"uncount"` (one less), and Ruby's on true and false: `&"toggle"`
## (not), `&"and"`, `&"or"` (the operand or the variable, as Ruby's: only
## false and nil are false, 0 is true), `&"xor"` (two numbers' bits, or
## true or false against the operand). Returns what it holds after; true
## and false are kept as texts and read back as they were set.
func get_local_variable(...args: Array) -> Variant:
	var at := 0
	var event_id := 0
	var map_id := 0
	if args.size() > 1 and not (args[0] is String or args[0] is StringName):
		if args.size() > 2 and args[1] is int:
			map_id = int(args[0])
			event_id = int(args[1])
			at = 2
		else:
			event_id = int(args[0])
			at = 1
	var name := _local_variable(str(args[at]) if at < args.size() else "", event_id, map_id)
	if name.is_empty():
		return null
	var operation: StringName = StringName(str(args[at + 1])) if args.size() > at + 1 else &""
	var operand: Variant = args[at + 2] if args.size() > at + 2 else null
	var held: Variant = _read_kept(_story().value(name))
	match operation:
		&"":
			return held
		&"del":
			_story().set_value(name, null)
			return null
		&"set":
			held = operand
		&"add":
			held += operand
		&"sub":
			held -= operand
		&"mul":
			held *= operand
		&"div":
			# Whole numbers round down, as Ruby's: -7 / 2 is -4.
			held = (
				floori(float(held) / operand)
				if held is int and operand is int
				else held / float(operand)
			)
		&"mod":
			held = (
				posmod(held, operand) if held is int and operand is int else fposmod(held, operand)
			)
		&"count":
			held += 1
		&"uncount":
			held -= 1
		&"toggle":
			held = not _true_in_ruby(held)
		&"and":
			held = operand if _true_in_ruby(held) else held
		&"or":
			held = held if _true_in_ruby(held) else operand
		&"xor":
			if held is int and operand is int:
				held = held ^ operand
			elif held is bool:
				held = held != _true_in_ruby(operand)
			else:
				_unsupported("get_local_variable's xor of %s" % type_string(typeof(held)))
		_:
			_unsupported("get_local_variable's operation %s" % operation)
			return held
	_story().set_value(name, _kept(held))
	return _read_kept(_story().value(name))


## Sets local variable `id_var` of event `id_event` (0: this one) of the
## map numbered `id_map` (0: this one) to `value` (`set_local_variable`).
func set_local_variable(value: Variant, id_var: Variant, id_event := 0, id_map := 0) -> void:
	var name := _local_variable(str(id_var), id_event, id_map)
	if not name.is_empty():
		_story().set_value(name, _kept(value))


## Studio's `current_time`, in minutes: the game's calendar's, or the
## player's clock's with switch 7 (see `studio_clock.gd`).
func current_time() -> int:
	return _StudioClock.current_time(_story())


## Turns local switch `letter` of event `event_id` (0: this one) of the map
## numbered `map_id` (0: this one) off now, and on once `minutes` of
## `current_time` have passed, the player on that map (`trigger_event_in`).
func trigger_event_in(minutes: int, letter: String, event_id := 0, map_id := 0) -> void:
	var at := _local_variable(String(_StudioClock.TIMED_AT), event_id, map_id)
	if at.is_empty():
		return
	_story().set_value(at, current_time() + minutes)
	_story().set_value(_local_variable(String(_StudioClock.TIMED_LETTER), event_id, map_id), letter)
	set_local(letter, false, event_id, _map_named(map_id))


## The minutes left until the timed event of event `event_id` (0: this
## one) of the map numbered `map_id` turns its switch on; 0 if none
## (`timed_event_remaining_time`).
func timed_event_remaining_time(event_id := 0, map_id := 0) -> int:
	var at := _local_variable(String(_StudioClock.TIMED_AT), event_id, map_id)
	if at.is_empty() or not _story().has_value(at):
		return 0
	return int(_story().value(at)) - current_time()


## The reference's honey tree `id` (`honey_tree_event`, feature 42,
## `Wildgrass.honey_trees`): a Pokémon there says `wg.honey_tree.slathered`
## and, once it may be fought, comes out for a wild battle once the script
## ends (as `call_battle_wild`), the tree empty again; else, or with none
## there (`wg.honey_tree.sweet_scent` said first), the player with Honey is
## asked `wg.honey_tree.slather`: yes, one is taken and the tree slathered.
func honey_tree_event(id: int) -> void:
	var trees: WgHoneyTrees = _events().honey_trees
	if trees == null:
		_unsupported("honey trees (no honey trees)")
		return
	if trees.has_pokemon(id):
		await say("wg.honey_tree.slathered")
		if trees.can_battle(id):
			var found := trees.take(id)
			if not found.is_empty():
				call_battle_wild(found["species"], found["level"])
			return
	else:
		await say("wg.honey_tree.sweet_scent")
	var honey := StringName(trees.config().honey_item)
	if not has_item(honey):
		return
	var dialogue: WgDialogueService = _events().dialogue
	if dialogue == null:
		return
	if bool(await dialogue.confirm("wg.honey_tree.slather", _events().message_options())):
		take_item(honey)
		trees.slather(id)


## The tone of the hour shown at once, the player's clock read again with
## switch 7 (`TJN.force_update_tone`).
func force_update_tone() -> void:
	_StudioClock.force_update_tone(_story(), _events().daytime)


## Studio's trainer `id` as its data (`data_trainer`): its `name` and its
## class, `trainer_class` (Studio's `class_name`), in the language shown;
## empty if unknown.
func data_trainer(id: int) -> _StudioTrainerData:
	var battles: WgBattlesService = _events().battles
	var trainer: WgTrainer = (
		battles.trainers.find(StringName(_StudioEvents.TRAINER_ID % id))
		if battles != null and battles.trainers != null
		else null
	)
	return _StudioTrainerData.new(trainer, _events().texts)


## The story value holding local variable `variable` of event `event_id` of
## map `map_id`, as the local switches name theirs; empty if none.
func _local_variable(variable: String, event_id: int, map_id: int) -> StringName:
	if variable.is_empty():
		return &""
	var map := _map_named(map_id)
	if map_id != 0 and map.is_empty():
		return &""
	return _local(variable, event_id, map)


## The engine's map Studio numbers `map_id`: empty for 0, or if the map
## config's numbers have none (logged).
func _map_named(map_id: int) -> StringName:
	if map_id == 0:
		return &""
	var named: StringName = _events().maps.map_of_number(map_id)
	if named.is_empty():
		_events().log.error(
			&"events", "no map numbered %d: give it in the map config's numbers" % map_id
		)
	return named


## The event on the cell the player faces that it meets (`WgWalker.height`);
## null if none.
func _faced_event() -> WgEvent:
	var player_walker := player
	if player_walker == null:
		return null
	var found := _events().triggers.at(
		player_walker.cell + player_walker.facing, player_walker.level, player_walker
	)
	return found[0] if not found.is_empty() else null


## True if `event`'s page starts by calling common event `common`, past its
## comments and its switches and variables set (the reference's
## `FEC_SKIP_CODES`).
static func _calls_first(event: WgEvent, common: int) -> bool:
	for command in event.page.commands:
		if (
			command is WgEventComment
			or command is WgEventSetSwitches
			or command is WgEventSetVariables
		):
			continue
		return (
			command is WgEventCallCommon and (command as WgEventCallCommon).common_event == common
		)
	return false


## `value` as the story keeps it: true and false as texts.
static func _kept(value: Variant) -> Variant:
	if value is bool:
		return TRUE_KEPT if value else FALSE_KEPT
	return value


## A value the story kept, true and false read back.
static func _read_kept(value: Variant) -> Variant:
	if value is String and (value == TRUE_KEPT or value == FALSE_KEPT):
		return value == TRUE_KEPT
	return value


## True as Ruby's: anything but false and nil.
static func _true_in_ruby(value: Variant) -> bool:
	return value != null and not (value is bool and not value)
