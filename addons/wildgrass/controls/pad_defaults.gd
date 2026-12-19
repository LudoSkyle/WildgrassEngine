## The joypad every game gets (feature 44), Studio's buttons by their place
## on the pad: A confirms, B cancels and runs, X opens the map's menu
## (START too), Y the registered items; L, R, L2 and R2 drive the PC; the
## pad's directions and the left stick move. Added to Godot's input map as
## the engine starts: an action gets only the buttons it lacks, a game's
## own kept; an action the game lacks is made, `menu` with Escape and `run`
## with Shift, the keys of before.
extends RefCounted

## The map's menu.
const MENU := "menu"
## Held on the map: the player runs.
const RUN := "run"
## The dead zone of an action made.
const DEAD_ZONE := 0.2

## Each action's joypad buttons; an [axis, side] is a stick or a trigger
## pushed that way.
const BUTTONS: Dictionary[String, Array] = {
	"ui_accept": [JOY_BUTTON_A],
	"ui_cancel": [JOY_BUTTON_B],
	"ui_focus_next": [JOY_BUTTON_X],
	"ui_focus_prev": [JOY_BUTTON_Y],
	"ui_up": [JOY_BUTTON_DPAD_UP, [JOY_AXIS_LEFT_Y, -1.0]],
	"ui_down": [JOY_BUTTON_DPAD_DOWN, [JOY_AXIS_LEFT_Y, 1.0]],
	"ui_left": [JOY_BUTTON_DPAD_LEFT, [JOY_AXIS_LEFT_X, -1.0]],
	"ui_right": [JOY_BUTTON_DPAD_RIGHT, [JOY_AXIS_LEFT_X, 1.0]],
	MENU: [JOY_BUTTON_X, JOY_BUTTON_START],
	RUN: [JOY_BUTTON_B],
	"button_l": [JOY_BUTTON_LEFT_SHOULDER],
	"button_r": [JOY_BUTTON_RIGHT_SHOULDER],
	"button_l2": [[JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"button_r2": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]],
}

## The keys of an action made, by their place: the map's menu and the run
## keep the keys they had (`ui_cancel`'s Escape, the wiki's Shift).
const KEYS: Dictionary[String, Array] = {
	MENU: [KEY_ESCAPE],
	RUN: [KEY_SHIFT],
}


## The joypad event of `button`, an entry of `BUTTONS`.
static func button_event(button: Variant) -> InputEvent:
	if button is Array:
		var motion := InputEventJoypadMotion.new()
		motion.axis = button[0] as JoyAxis
		motion.axis_value = float(button[1])
		return motion
	var pressed := InputEventJoypadButton.new()
	pressed.button_index = button as JoyButton
	return pressed


## True if `events` has the joypad `event` already: its button, or its
## axis that way.
static func has_button(events: Array, event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	var push := event as InputEventJoypadMotion
	for given: Variant in events:
		if given is InputEventJoypadButton and button != null:
			if (given as InputEventJoypadButton).button_index == button.button_index:
				return true
		elif given is InputEventJoypadMotion and push != null:
			var motion := given as InputEventJoypadMotion
			if motion.axis == push.axis and signf(motion.axis_value) == signf(push.axis_value):
				return true
	return false


## `events` with the joypad buttons of `action` it lacks.
static func with_buttons(action: String, events: Array) -> Array:
	var given := events.duplicate()
	for button: Variant in BUTTONS.get(action, []):
		var pad := button_event(button)
		if not has_button(given, pad):
			given.append(pad)
	return given


## Adds the buttons to Godot's input map, each action made with its keys if
## missing. Returns what it did, for `remove`: {made: actions, added:
## action -> events}.
static func add_to_input_map() -> Dictionary:
	var made: Array[String] = []
	var added: Dictionary[String, Array] = {}
	for action: String in BUTTONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, DEAD_ZONE)
			made.append(action)
			for key: Variant in KEYS.get(action, []):
				var pressed := InputEventKey.new()
				pressed.physical_keycode = key as Key
				InputMap.action_add_event(action, pressed)
		var had := InputMap.action_get_events(action)
		for event: InputEvent in with_buttons(action, had).slice(had.size()):
			InputMap.action_add_event(action, event)
			var list: Array = added.get_or_add(action, [])
			list.append(event)
	return {"made": made, "added": added}


## `add_to_input_map()` for a game that wants the joypad (the `controls`
## config's `joypad`); nothing, {} returned, for one that does not.
static func install(joypad: bool) -> Dictionary:
	return add_to_input_map() if joypad else {}


## Takes back what `add_to_input_map` did.
static func remove(done: Dictionary) -> void:
	var added: Dictionary = done.get("added", {})
	for action: String in added:
		if InputMap.has_action(action):
			for event: InputEvent in added[action]:
				InputMap.action_erase_event(action, event)
	for action: String in done.get("made", []):
		if InputMap.has_action(action):
			InputMap.erase_action(action)
