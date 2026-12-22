## Studio's keys. Its buttons are the Godot actions the engine already takes
## for them: A `ui_accept`, B `ui_cancel`, X `ui_focus_next`, Y
## `ui_focus_prev`, the directions `ui_up`… The map's menu has its own
## action, `menu`; L, R, L2 and R2 theirs, `button_l`… (the PC's); L3, R3,
## START, SELECT and HOME theirs too, `button_l3`…, which only scripts read
## (`input.press(&"START")`), on the reference's keys alone. Each
## gets Studio's keyboard keys, by their place on the keyboard: Z Q S D on
## an AZERTY keyboard are W A S D on a QWERTY one.
## Each gets the engine's joypad buttons too (`pad_defaults.gd`), the
## reference's: A, B, X, Y, the pad's directions and the left stick; L3,
## R3, START and SELECT get theirs here (`PADS`), HOME has none.
## Godot's own keys stay.
extends RefCounted

const _PadDefaults := preload("res://addons/wildgrass/controls/pad_defaults.gd")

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
	"button_l3": [KEY_4, KEY_Y, KEY_F2],
	"button_r3": [KEY_5, KEY_U, KEY_F3],
	"button_start": [KEY_J, KEY_INSERT],
	"button_select": [KEY_H, KEY_PAUSE],
	"button_home": [KEY_SEMICOLON, KEY_HOME],
}

## The joypad's button of those the engine does not use, the reference's.
const PADS: Dictionary[String, JoyButton] = {
	"button_l3": JOY_BUTTON_LEFT_STICK,
	"button_r3": JOY_BUTTON_RIGHT_STICK,
	"button_start": JOY_BUTTON_START,
	"button_select": JOY_BUTTON_BACK,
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
	&"L3": "button_l3",
	&"R3": "button_r3",
	&"START": "button_start",
	&"SELECT": "button_select",
	&"HOME": "button_home",
}


## The action of Studio's button `button` (`&"B"`, `:b` alike); "" if it
## has none.
static func action_of(button: Variant) -> String:
	return BUTTON_ACTIONS.get(StringName(str(button).to_upper()), "")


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
		events = _PadDefaults.with_buttons(action, events)
		if PADS.has(action):
			var pad := _PadDefaults.button_event(PADS[action])
			if not _PadDefaults.has_button(events, pad):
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
