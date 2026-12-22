## The `debug` config: when the Debug entry shows, and what the engine's
## tools cycle through.
class_name WgDebugConfig
extends WgConfig

## The fastest the Speed tool makes the player: faster, a step crosses most
## of a cell in a frame.
const MAX_SPEED := 4.0
## Each key and what it is when wrongly written.
const KEYS: Dictionary[StringName, String] = {
	&"walk_through_key": "Ctrl",
	&"win_key": "F4",
	&"lose_key": "F5",
	&"flee_key": "F6",
	&"catch_key": "F7",
}

## `"auto"`: in debug builds only; `"true"`, `"false"` (JSON's true and
## false too).
@export var enabled := "auto"
## The hours the Hour tool forces, in turn: `[moment, hour]`.
@export var hours: Array = [["dawn", 6.5], ["day", 12.0], ["dusk", 19.0], ["night", 23.0]]
## The player's speeds the Speed tool cycles, up to `MAX_SPEED`.
@export var speeds: Array = [1.0, 2.0, 4.0]
## The key held to walk through walls, the reference's: a key's name as
## Godot reads it (`OS.find_keycode_from_string`), on the keyboard's place.
@export var walk_through_key := "Ctrl"
## The keys that end a battle at once: won, lost, fled, the foe caught;
## names as `walk_through_key`'s.
@export var win_key := "F4"
@export var lose_key := "F5"
@export var flee_key := "F6"
@export var catch_key := "F7"
## The level of a Pokémon the Give tool gives.
@export var give_level := 50


## JSON's true and false read as "true" and "false".
func load_data(data: Dictionary, source: String) -> PackedStringArray:
	if data.get("enabled") is bool:
		data = data.duplicate()
		data["enabled"] = "true" if data["enabled"] else "false"
	return super.load_data(data, source)


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if enabled not in ["auto", "true", "false"]:
		problems.append('enabled must be "auto", true or false, got "%s"; using "auto"' % enabled)
		enabled = "auto"
	var kept_hours := []
	for written: Variant in hours:
		var hour: Array = written if written is Array else []
		if not (
			hour.size() == 2
			and (hour[1] is float or hour[1] is int)
			and float(hour[1]) >= 0.0
			and float(hour[1]) < 24.0
		):
			problems.append(
				(
					"hours: each is [moment, hour from 0 to 24], got %s; left out"
					% JSON.stringify(written)
				)
			)
		elif kept_hours.any(
			func(kept: Array) -> bool: return is_equal_approx(kept[1], float(hour[1]))
		):
			problems.append("hours: %s is there already; left out" % float(hour[1]))
		else:
			kept_hours.append([str(hour[0]), float(hour[1])])
	hours = kept_hours
	var kept_speeds := []
	for speed: Variant in speeds:
		if (speed is float or speed is int) and float(speed) > 0.0 and float(speed) <= MAX_SPEED:
			kept_speeds.append(float(speed))
		else:
			problems.append(
				(
					"speeds go from above 0 to %s, got %s; left out"
					% [MAX_SPEED, JSON.stringify(speed)]
				)
			)
	speeds = kept_speeds if not kept_speeds.is_empty() else [1.0]
	for key in KEYS:
		if OS.find_keycode_from_string(str(get(key))) == KEY_NONE:
			problems.append('%s "%s" is no key; using "%s"' % [key, get(key), KEYS[key]])
			set(key, KEYS[key])
	if give_level < 1 or give_level > 100:
		problems.append("give_level goes from 1 to 100, got %d; using 50" % give_level)
		give_level = 50
	return problems
