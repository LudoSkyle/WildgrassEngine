## The player's controls (feature 44): each row's action shown as four key
## cells and one pad cell, changed in Godot's input map at once, kept with
## the options (`options.json`, under `controls`), put back by `reset()`.
## What the game, the engine's joypad and an import module gave is the
## default: `capture_defaults()` keeps it, before the player's changes are
## applied.
class_name WgControlsService
extends RefCounted

## A row's action changed.
signal changed(action: String)

## Key cells per row; the pad cell comes after them.
const KEY_CELLS := 4
const PAD_CELL := KEY_CELLS
## Where the options keep the player's changes.
const STORED := "controls"
## A stick or trigger pushed this far is taken by a pad cell.
const PUSH := 0.5
## The names a pad's buttons show, by their place on the pad.
const BUTTON_NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_GUIDE: "Home",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "↑",
	JOY_BUTTON_DPAD_DOWN: "↓",
	JOY_BUTTON_DPAD_LEFT: "←",
	JOY_BUTTON_DPAD_RIGHT: "→",
}
## The names of an axis pushed one way: [negative, positive].
const AXIS_NAMES: Dictionary[JoyAxis, Array] = {
	JOY_AXIS_LEFT_X: ["L←", "L→"],
	JOY_AXIS_LEFT_Y: ["L↑", "L↓"],
	JOY_AXIS_RIGHT_X: ["R←", "R→"],
	JOY_AXIS_RIGHT_Y: ["R↑", "R↓"],
	JOY_AXIS_TRIGGER_LEFT: ["LT", "LT"],
	JOY_AXIS_TRIGGER_RIGHT: ["RT", "RT"],
}

@warning_ignore("shadowed_global_identifier") var log: WgLogService

var _config: WgConfigService
var _options: WgOptionsService
## action -> its events before the player's changes.
var _defaults: Dictionary[String, Array] = {}


func _init(
	logger: WgLogService, config_registry: WgConfigService, options: WgOptionsService
) -> void:
	log = logger
	_config = config_registry
	_options = options


func config() -> WgControlsConfig:
	return _config.get_config(&"controls") as WgControlsConfig


## The rows shown: the config's whose action the input map has.
func rows() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for row in config().rows:
		if InputMap.has_action(str(row["action"])):
			shown.append(row)
	return shown


## The actions of the rows shown.
func actions() -> Array[String]:
	var found: Array[String] = []
	for row in rows():
		found.append(str(row["action"]))
	return found


## Keeps every row's events as they are now, the defaults `reset()` puts
## back.
func capture_defaults() -> void:
	_defaults.clear()
	for action in actions():
		_defaults[action] = InputMap.action_get_events(action)


## The defaults kept, then the player's changes applied: as the engine
## starts, the options read.
func start() -> void:
	add_option()
	capture_defaults()
	read()


## The options' entry that opens the controls screen, last of the default
## order.
func add_option() -> void:
	(
		_options
		. add_option(
			&"controls",
			{
				"name": "wg.options.controls",
				"description": "wg.options.controls_help",
				"opens": &"controls",
			}
		)
	)


## The four key cells of `action`: its first keys without a modifier held,
## null for an empty cell.
func keys_of(action: String) -> Array:
	var cells := []
	for event in _events(action):
		if cells.size() < KEY_CELLS and _is_cell_key(event):
			cells.append(event)
	cells.resize(KEY_CELLS)
	return cells


## The pad cell of `action`: its first joypad event that is not the left
## stick (always kept, never shown); null if none.
func pad_of(action: String) -> InputEvent:
	for event in _events(action):
		if _is_cell_pad(event):
			return event
	return null


## Cell `cell` of `action`: a key cell's key, or the pad cell's event.
func cell(action: String, at: int) -> InputEvent:
	return pad_of(action) if at == PAD_CELL else keys_of(action)[at]


## Puts `event` in cell `at` of `action` (null empties it), the input map
## changed at once. The same input in another cell of the action leaves it.
## The keys fill the cells from the first: an empty cell is never kept
## before a key, as the input map keeps no empty place.
func set_cell(action: String, at: int, event: InputEvent) -> void:
	var keys := keys_of(action)
	var pad := pad_of(action)
	var given := _cell_event(event)
	if at == PAD_CELL:
		pad = given
	else:
		for other in KEY_CELLS:
			if other != at and given != null and same(keys[other], given):
				keys[other] = null
		keys[at] = given
	_rebuild(action, keys, pad)
	changed.emit(action)


## The rows' actions that have `event` in a cell, `except` left out, in the
## rows' order: a key can be several actions' (Studio's X key opens the
## map's menu too).
func owners_of(event: InputEvent, except := "") -> Array[String]:
	var found: Array[String] = []
	for action in actions():
		if action == except:
			continue
		for at in KEY_CELLS + 1:
			if same(cell(action, at), event):
				found.append(action)
				break
	return found


## True if `action` must keep an input and `event` is its last one.
func would_empty(action: String, event: InputEvent) -> bool:
	if not action in config().needed:
		return false
	for at in KEY_CELLS + 1:
		var given := cell(action, at)
		if given != null and not same(given, event):
			return false
	return true


## Takes `event` from the cells of `action`.
func take(action: String, event: InputEvent) -> void:
	for at in KEY_CELLS + 1:
		if same(cell(action, at), event):
			set_cell(action, at, null)
			return


## Every row's action as its default, the player's changes forgotten.
func reset() -> void:
	for action: String in _defaults:
		if InputMap.has_action(action):
			_set_events(action, _defaults[action])
			changed.emit(action)
	_options.store(STORED, null)


## True if the action's cells are not its defaults'.
func is_changed(action: String) -> bool:
	return _cells_data(action) != _cells_data(action, _defaults.get(action, []))


## Keeps the changed actions' cells in the options; written by the options'
## next `write()`.
func keep() -> void:
	var kept := {}
	for action in actions():
		if is_changed(action):
			kept[action] = _cells_data(action)
	_options.store(STORED, kept if not kept.is_empty() else null)


## Applies the player's changes the options read. An action no row shows is
## dropped, logged.
func read() -> void:
	var stored: Variant = _options.stored(STORED)
	if not stored is Dictionary:
		return
	var shown := actions()
	for action: String in stored:
		var data: Variant = stored[action]
		if not action in shown or not data is Dictionary:
			log.warn(&"controls", "kept controls of '%s': no such row; dropped" % action)
			continue
		var keys := []
		for key: Variant in (data as Dictionary).get("keys", []):
			keys.append(_key_from(key))
		keys.resize(KEY_CELLS)
		_rebuild(action, keys, _pad_from((data as Dictionary).get("pad")))


## True if `a` and `b` are the same input: a key by its place (a side for
## Shift, Ctrl and Alt matters only when both have one), a pad button, an
## axis pushed the same way.
static func same(a: InputEvent, b: InputEvent) -> bool:
	if a == null or b == null:
		return false
	if a is InputEventKey and b is InputEventKey:
		var one := a as InputEventKey
		var two := b as InputEventKey
		return (
			_code(one) == _code(two)
			and (
				one.location == two.location
				or one.location == KEY_LOCATION_UNSPECIFIED
				or two.location == KEY_LOCATION_UNSPECIFIED
			)
		)
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (
			(a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
		)
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		var one := a as InputEventJoypadMotion
		var two := b as InputEventJoypadMotion
		return one.axis == two.axis and signf(one.axis_value) == signf(two.axis_value)
	return false


## True if `event`, pressed, can go in a cell: a key for a key cell, a pad
## button or an axis pushed past `PUSH` for the pad cell.
static func takes(event: InputEvent, pad: bool) -> bool:
	if pad:
		if event is InputEventJoypadButton:
			return (event as InputEventJoypadButton).pressed
		var motion := event as InputEventJoypadMotion
		return motion != null and absf(motion.axis_value) >= PUSH
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and _code(key) != KEY_NONE


## The name of a cell's input, as the player's keyboard and a pad show it;
## empty for none.
static func name_of(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code := (
			_shown_code(key.physical_keycode) if key.physical_keycode != KEY_NONE else key.keycode
		)
		return OS.get_keycode_string(code if code != KEY_NONE else key.physical_keycode)
	if event is InputEventJoypadButton:
		var index := (event as InputEventJoypadButton).button_index
		return BUTTON_NAMES.get(index, str(index))
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		var names: Array = AXIS_NAMES.get(motion.axis, [str(motion.axis), str(motion.axis)])
		return str(names[1 if motion.axis_value > 0.0 else 0])
	return ""


## The key the player's keyboard shows at `place`; `place` itself without
## a keyboard's layout (headless).
static func _shown_code(place: Key) -> Key:
	if DisplayServer.get_name() == "headless":
		return place
	return DisplayServer.keyboard_get_keycode_from_physical(place)


static func _code(key: InputEventKey) -> Key:
	return key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode


static func _is_cell_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return (
		key != null
		and not key.shift_pressed
		and not key.ctrl_pressed
		and not key.alt_pressed
		and not key.meta_pressed
	)


static func _is_cell_pad(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return true
	var motion := event as InputEventJoypadMotion
	return motion != null and motion.axis != JOY_AXIS_LEFT_X and motion.axis != JOY_AXIS_LEFT_Y


## A cell's own copy of `event`: a key by its place, a pad button, an axis
## pushed fully that way; null for none.
static func _cell_event(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var key := InputEventKey.new()
		key.physical_keycode = _code(event as InputEventKey)
		key.location = (event as InputEventKey).location
		return key
	if event is InputEventJoypadButton:
		var button := InputEventJoypadButton.new()
		button.button_index = (event as InputEventJoypadButton).button_index
		return button
	if event is InputEventJoypadMotion:
		var motion := InputEventJoypadMotion.new()
		motion.axis = (event as InputEventJoypadMotion).axis
		motion.axis_value = signf((event as InputEventJoypadMotion).axis_value)
		return motion
	return null


func _events(action: String) -> Array[InputEvent]:
	return InputMap.action_get_events(action) if InputMap.has_action(action) else []


## The action's events again: its key cells, then what no cell shows (keys
## with a modifier, keys past the fourth, the left stick), then its pad
## cell.
func _rebuild(action: String, keys: Array, pad: InputEvent) -> void:
	var shown := keys_of(action)
	var shown_pad := pad_of(action)
	var events: Array = []
	for key: Variant in keys:
		if key != null:
			events.append(key)
	for event in _events(action):
		if not event in shown and event != shown_pad:
			events.append(event)
	if pad != null:
		events.append(pad)
	_set_events(action, events)


func _set_events(action: String, events: Array) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


## The cells of `action` (its events now, or `events`) as the options keep
## them: {keys: [[code, side] or null], pad: {button} or {axis, side} or
## null}.
func _cells_data(action: String, events: Variant = null) -> Dictionary:
	var keys := []
	var pad: Variant = null
	var given: Array = events if events is Array else _events(action)
	for event: InputEvent in given:
		if keys.size() < KEY_CELLS and _is_cell_key(event):
			var key := event as InputEventKey
			keys.append([int(_code(key)), int(key.location)])
		elif pad == null and _is_cell_pad(event):
			pad = _pad_data(event)
	keys.resize(KEY_CELLS)
	return {"keys": keys, "pad": pad}


static func _pad_data(event: InputEvent) -> Dictionary:
	if event is InputEventJoypadButton:
		return {"button": int((event as InputEventJoypadButton).button_index)}
	var motion := event as InputEventJoypadMotion
	return {"axis": int(motion.axis), "side": int(signf(motion.axis_value))}


static func _key_from(kept: Variant) -> InputEvent:
	if not kept is Array or (kept as Array).size() < 2:
		return null
	var key := InputEventKey.new()
	key.physical_keycode = int(kept[0]) as Key
	key.location = int(kept[1]) as KeyLocation
	return key


static func _pad_from(kept: Variant) -> InputEvent:
	if not kept is Dictionary:
		return null
	var data := kept as Dictionary
	if data.has("button"):
		var button := InputEventJoypadButton.new()
		button.button_index = int(data["button"]) as JoyButton
		return button
	if data.has("axis"):
		var motion := InputEventJoypadMotion.new()
		motion.axis = int(data["axis"]) as JoyAxis
		motion.axis_value = float(data.get("side", 1))
		return motion
	return null
