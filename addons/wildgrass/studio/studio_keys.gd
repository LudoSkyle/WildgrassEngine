## Studio's keys. Its buttons are the Godot actions the engine already takes
## for them: A `ui_accept`, B `ui_cancel`, X `ui_focus_next`, Y
## `ui_focus_prev`, the directions `ui_up`… The map's menu has its own
## action, `menu`; L, R, L2 and R2 theirs, `button_l`… (the PC's). Each
## gets Studio's keyboard keys, by their place on the keyboard: Z Q S D on
## an AZERTY keyboard are W A S D on a QWERTY one.
## Each gets the reference's joypad button too: A, B, X, Y, the pad's
## directions and the left stick. Godot's own keys stay.
extends RefCounted

## The map's menu action: Studio's X (V, the menu key, the keypad's 3), and
## Escape, as in Pokémon Mirage.
const MENU := "menu"
## Each action's keys: a physical key, or [key, side] for one side's.
const KEYS: Dictionary[String, Array] = {
	"ui_accept": [KEY_C, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER],
	"ui_cancel": [KEY_X, KEY_BACKSPACE, KEY_ESCAPE, [KEY_SHIFT, KEY_LOCATION_LEFT]],
	"ui_focus_next": [KEY_V, KEY_MENU, KEY_KP_3],
	"ui_focus_prev": [KEY_B, KEY_KP_1, [KEY_SHIFT, KEY_LOCATION_RIGHT]],
	"ui_up": [KEY_UP, KEY_W, KEY_KP_8],
	"ui_down": [KEY_DOWN, KEY_S, KEY_KP_2],
	"ui_left": [KEY_LEFT, KEY_A, KEY_KP_4],
	"ui_right": [KEY_RIGHT, KEY_D, KEY_KP_6],
	MENU: [KEY_V, KEY_MENU, KEY_KP_3, KEY_ESCAPE],
	"button_l": [KEY_F, KEY_1, KEY_KP_7],
	"button_r": [KEY_G, KEY_3, KEY_KP_9],
	"button_l2": [KEY_R],
	"button_r2": [KEY_T],
}

## Each action's joypad buttons, the reference's (its A -1, B -2, X -3,
## Y -4, the directions -13 to -16), by their place on the pad; an
## [axis, side] is the left stick pushed that way, as the reference reads.
const BUTTONS: Dictionary[String, Array] = {
	"ui_accept": [JOY_BUTTON_A],
	"ui_cancel": [JOY_BUTTON_B],
	"ui_focus_next": [JOY_BUTTON_X],
	"ui_focus_prev": [JOY_BUTTON_Y],
	"ui_up": [JOY_BUTTON_DPAD_UP, [JOY_AXIS_LEFT_Y, -1.0]],
	"ui_down": [JOY_BUTTON_DPAD_DOWN, [JOY_AXIS_LEFT_Y, 1.0]],
	"ui_left": [JOY_BUTTON_DPAD_LEFT, [JOY_AXIS_LEFT_X, -1.0]],
	"ui_right": [JOY_BUTTON_DPAD_RIGHT, [JOY_AXIS_LEFT_X, 1.0]],
	MENU: [JOY_BUTTON_X],
	"button_l": [JOY_BUTTON_LEFT_SHOULDER],
	"button_r": [JOY_BUTTON_RIGHT_SHOULDER],
	"button_l2": [[JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"button_r2": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]],
}

## Studio's buttons as its scripts name them (`Input.press?(:B)`): the
## action of each. B is also the run's: Studio's movement runs on
## `ui_cancel` (`studio.gd`).
const BUTTON_ACTIONS: Dictionary[StringName, String] = {
	&"A": "ui_accept",
	&"B": "ui_cancel",
	&"X": "ui_focus_next",
	&"Y": "ui_focus_prev",
	&"UP": "ui_up",
	&"DOWN": "ui_down",
	&"LEFT": "ui_left",
	&"RIGHT": "ui_right",
	&"L": "button_l",
	&"R": "button_r",
	&"L2": "button_l2",
	&"R2": "button_r2",
}


## The action of Studio's button `button` (`&"B"`, `:b` alike); "" if it
## has none.
static func action_of(button: Variant) -> String:
	return BUTTON_ACTIONS.get(StringName(str(button).to_upper()), "")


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


## The key event of `key`, an entry of `KEYS`.
static func key_event(key: Variant) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = (key[0] if key is Array else key) as Key
	if key is Array:
		event.location = key[1] as KeyLocation
	return event


## True if `events` has `key` already, by its key or its place, alone.
static func has_key(events: Array, key: InputEventKey) -> bool:
	for event: Variant in events:
		var given := event as InputEventKey
		if (
			given == null
			or given.shift_pressed
			or given.ctrl_pressed
			or given.alt_pressed
			or given.meta_pressed
		):
			continue
		var code := key.physical_keycode
		if (
			(given.physical_keycode == code or given.keycode == code)
			and given.location == key.location
		):
			return true
	return false


## Each action's events once Studio's keys are added to `events_of(action)`
## (its events now, [] for an action not there): those it lacks only.
static func added(events_of: Callable) -> Dictionary[String, Array]:
	var given: Dictionary[String, Array] = {}
	for action: String in KEYS:
		var events: Array = (events_of.call(action) as Array).duplicate()
		for key: Variant in KEYS[action]:
			var event := key_event(key)
			if not has_key(events, event):
				events.append(event)
		for button: Variant in BUTTONS.get(action, []):
			var pad := button_event(button)
			if not has_button(events, pad):
				events.append(pad)
		given[action] = events
	return given


## Adds Studio's keys to Godot's input map, the `menu` action made if
## missing. Returns what it did, for `remove`: {made: actions, added:
## action -> events}.
static func add_to_input_map() -> Dictionary:
	var made: Array[String] = []
	var added_events: Dictionary[String, Array] = {}
	var all := added(
		func(action: String) -> Array:
			return InputMap.action_get_events(action) if InputMap.has_action(action) else []
	)
	for action: String in all:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			made.append(action)
		var had := InputMap.action_get_events(action)
		for event: InputEvent in all[action]:
			if not event in had:
				InputMap.action_add_event(action, event)
				var added: Array = added_events.get_or_add(action, [])
				added.append(event)
	return {"made": made, "added": added_events}


## Takes back what `add_to_input_map` did.
static func remove(done: Dictionary) -> void:
	var added_events: Dictionary = done.get("added", {})
	for action: String in added_events:
		if InputMap.has_action(action):
			for event: InputEvent in added_events[action]:
				InputMap.action_erase_event(action, event)
	for action: String in done.get("made", []):
		if InputMap.has_action(action):
			InputMap.erase_action(action)


## Studio's keys as a Godot project's input settings, from its settings now
## (`setting_of(name)`, an `input/<action>` setting, {} if none): each
## `input/<action>` that lacks some of them, Godot's own keys and the
## action's dead zone kept. A project imported again gets none.
static func settings(setting_of: Callable) -> Dictionary:
	var given := {}
	var all := added(
		func(action: String) -> Array:
			return (setting_of.call("input/" + action) as Dictionary).get("events", [])
	)
	for action: String in all:
		var current: Dictionary = setting_of.call("input/" + action)
		if (current.get("events", []) as Array).size() == all[action].size():
			continue
		var setting := current.duplicate()
		setting["deadzone"] = current.get("deadzone", 0.2)
		setting["events"] = all[action]
		given["input/" + action] = setting
	return given
