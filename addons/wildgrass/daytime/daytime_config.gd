## The `daytime` config: where the hour comes from, the moments of the day
## with their tint and light, and the sets of tones of the screen a game
## chooses from.
class_name WgDaytimeConfig
extends WgConfig

## `real`: the player's clock; `game`: an hour of the game's own.
@export_enum("real", "game") var source := "real"
## Where a new game's own hour starts.
@export var start_hour := 12.0
## Game minutes for each second of the game clock.
@export var minutes_per_second := 1.0
## moment -> `{tint, light}`: a colour (or "#rrggbb", or [r, g, b]) and the
## strength of lights at night, 0 to 1.
@export var moments: Dictionary[String, Dictionary] = {
	"night": {"tint": Color(0.38, 0.44, 0.78), "light": 1.0},
	"dawn": {"tint": Color(0.96, 0.86, 0.92), "light": 0.0},
	"day": {"tint": Color(1, 1, 1), "light": 0.0},
	"dusk": {"tint": Color(1, 0.76, 0.58), "light": 0.0},
}
## The day as marks `[hour, moment]`, in order; between two the tint glides,
## two of the same moment make a plateau.
@export var keys: Array = [
	[0.0, "night"],
	[5.5, "night"],
	[6.5, "dawn"],
	[7.5, "day"],
	[17.5, "day"],
	[19.0, "dusk"],
	[20.5, "night"],
	[24.0, "night"]
]
## moment -> the story flags on during it (feature 31: a Studio project's
## switches 10 to 14, its groups and events reading them); the flags of the
## other moments are cleared. None by default.
@export var moment_flags: Dictionary = {}
## A story flag that turns the day and night on (a Studio project's switch
## 10): while it is off, the maps are neither tinted nor toned, and the
## moments' flags and values are left as they are. Empty: always on.
@export var on_flag := ""
## moment -> the story values set as it starts (`{"variable_17": 0}`). None by
## default.
@export var moment_values: Dictionary = {}
## name -> a day of tones of the screen (feature 21's tone: red, green and
## blue added, -255 to 255, gray 0 to 255), over the maps outside:
## - `tones`: marks `[hour, [red, green, blue, gray]]`, in order;
## - `glide`: true, the tone glides minute by minute from a mark to the next;
##   else it changes at each mark, over a third of a second;
## - `keys`: the moments' own marks while the set is chosen, as `keys`;
##   none: `keys`.
## The game chooses one (`Wildgrass.daytime.tone_set`), kept in its save.
@export var tone_sets: Dictionary[String, Dictionary] = {}
## The set of a new game; empty: none, the tints alone.
@export var tone_set := ""


## The colour of a written tint.
static func color_of(written: Variant) -> Color:
	if written is Color:
		return written
	if written is String and Color.html_is_valid(written):
		return Color.html(written)
	var parts: Array = written if written is Array else []
	if parts.size() >= 3:
		return Color(float(parts[0]), float(parts[1]), float(parts[2]))
	return Color.WHITE


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if minutes_per_second < 0.0:
		problems.append(
			"minutes_per_second cannot be negative, got %s; using 1" % minutes_per_second
		)
		minutes_per_second = 1.0
	if start_hour < 0.0 or start_hour >= 24.0:
		problems.append("start_hour must be from 0 to 24, got %s; using 12" % start_hour)
		start_hour = 12.0
	keys = _marks(keys, "keys", _moment_of, problems)
	if keys.is_empty():
		var first: String = (
			"day"
			if moments.has("day")
			else (str(moments.keys()[0]) if not moments.is_empty() else "")
		)
		if not first.is_empty():
			problems.append("keys needs a mark; using %s all day" % first)
			keys = [[0.0, first]]
	for named: String in tone_sets.keys():
		var tones: Variant = tone_sets[named].get("tones", [])
		var label := "tone_sets.%s." % named
		var marks := _marks(tones if tones is Array else [], label + "tones", _tone_of, problems)
		if marks.is_empty():
			problems.append("tone_sets.%s has no tone; left out" % named)
			tone_sets.erase(named)
			continue
		tone_sets[named]["tones"] = marks
		if tone_sets[named].has("keys"):
			var own: Variant = tone_sets[named]["keys"]
			var moment_marks := _marks(
				own if own is Array else [], label + "keys", _moment_of, problems
			)
			if moment_marks.is_empty():
				tone_sets[named].erase("keys")
			else:
				tone_sets[named]["keys"] = moment_marks
	if not tone_set.is_empty() and not tone_sets.has(tone_set):
		problems.append("tone_set: no set %s; none" % tone_set)
		tone_set = ""
	return problems


## The marks of `written` in order, each `[hour, what]` with `what` read by
## `read` (null: not one); the others left out, told in `problems`.
func _marks(written: Array, label: String, read: Callable, problems: PackedStringArray) -> Array:
	var kept := []
	var last := -1.0
	for mark: Variant in written:
		var pair: Array = mark if mark is Array else []
		var what: Variant = read.call(pair[1]) if pair.size() == 2 else null
		if what == null or not (pair[0] is float or pair[0] is int):
			var noun := "a tone" if label.ends_with("tones") else "a moment"
			problems.append(
				"%s: %s is not [hour, %s]; left out" % [label, JSON.stringify(mark), noun]
			)
		elif float(pair[0]) < last or float(pair[0]) < 0.0 or float(pair[0]) > 24.0:
			problems.append("%s: %s is out of order; left out" % [label, JSON.stringify(mark)])
		else:
			last = float(pair[0])
			kept.append([float(pair[0]), what])
	return kept


func _moment_of(written: Variant) -> Variant:
	return str(written) if moments.has(str(written)) else null


## A tone as 4 numbers (or read already), clamped; null if it is not one.
static func _tone_of(written: Variant) -> Variant:
	var parts: Array = written if written is Array else []
	if written is Vector4:
		var read: Vector4 = written
		parts = [read.x, read.y, read.z, read.w]
	if parts.size() != 4:
		return null
	for part: Variant in parts:
		if not (part is float or part is int):
			return null
	return Vector4(
		clampf(parts[0], -255, 255),
		clampf(parts[1], -255, 255),
		clampf(parts[2], -255, 255),
		clampf(parts[3], 0, 255)
	)
