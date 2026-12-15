## The day and night as the reference's (feature 16): its switches and
## variable of the moments, its hours, and its sets of tones of the screen,
## as the `daytime` config. The Studio layer's; nothing of the engine depends
## on it.
extends RefCounted

## The reference's switch of the day and night on, the game's own: off, no
## tone, the moments' switches and variable left as they are.
const ON_FLAG := "switch_10"
## Its switches of the moments of the day (feature 31): 11 day, 12 night,
## 13 morning, 14 evening.
const MOMENT_FLAGS := {
	"day": ["switch_11"],
	"night": ["switch_12"],
	"dawn": ["switch_13"],
	"dusk": ["switch_14"],
}
## Its variable of the moment, 17: 0 night, 1 evening, 2 morning, 3 day.
const MOMENT_VALUES := {
	"night": {"variable_17": 0},
	"dusk": {"variable_17": 1},
	"dawn": {"variable_17": 2},
	"day": {"variable_17": 3},
}
## The game's own clock's pace: a minute each 600 frames at 60 a second
## (switch 7 off; the Studio clock, feature 16).
const MINUTES_PER_SECOND := 0.1
## Its hours, as the night, the evening, the day and the morning start.
const DEFAULT_HOURS: Array[int] = [22, 19, 11, 7]
const WINTER_HOURS: Array[int] = [17, 16, 12, 10]
const FALL_HOURS: Array[int] = [19, 17, 11, 9]
## The platinum set's hours, ours: the night as its tones are the night's
## (the reference gives it its default hours, the night two hours late).
const PLATINUM_HOURS: Array[int] = [20, 17, 8, 5]
## Its five tones: the night, the evening, the night after midnight, the
## day, the morning.
const DEFAULT_TONES := [
	[-85, -85, -20, 0], [-17, -51, -34, 0], [-75, -75, -10, 0], [0, 0, 0, 0], [17, -17, -34, 0]
]
## Its sets of a tone each hour, from midnight.
const WINTER_TONES := [
	[-75, -75, -10, 0],
	[-80, -80, -10, 0],
	[-85, -85, -10, 0],
	[-80, -80, -12, 0],
	[-75, -75, -15, 0],
	[-65, -65, -18, 0],
	[-55, -55, -20, 0],
	[-25, -35, -22, 0],
	[-20, -25, -25, 0],
	[-15, -20, -30, 0],
	[-10, -17, -34, 0],
	[5, -8, -15, 0],
	[0, 0, -5, 0],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[-10, -25, -10, 0],
	[-17, -51, -34, 0],
	[-20, -43, -30, 0],
	[-35, -35, -25, 0],
	[-45, -45, -20, 0],
	[-55, -55, -15, 0],
	[-60, -60, -14, 0],
	[-65, -65, -13, 0],
	[-70, -70, -10, 0],
]
const PLATINUM_TONES := [
	[-52, -50, -5, 90],
	[-52, -50, -5, 90],
	[-52, -50, -5, 90],
	[-52, -50, -5, 90],
	[-40, -37, -5, 80],
	[-15, -25, 0, 50],
	[-15, -25, 0, 50],
	[28, 16, -25, 25],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[0, 0, 0, 0],
	[0, -10, -35, 20],
	[0, -38, -58, 45],
	[-35, -40, -32, 75],
	[-48, -46, -12, 90],
	[-48, -46, -12, 90],
	[-48, -46, -12, 90],
	[-48, -46, -12, 90],
]
## The set of a new game.
const NEW_GAME_SET := "default"


## The `daytime` config: the reference's switches and variable, its moments
## untinted (its tones do the work), its six sets.
static func config() -> Dictionary:
	return {
		"on_flag": ON_FLAG,
		"minutes_per_second": MINUTES_PER_SECOND,
		"moment_flags": MOMENT_FLAGS.duplicate(true),
		"moment_values": MOMENT_VALUES.duplicate(true),
		"moments":
		{
			"night": {"tint": "#ffffff", "light": 1.0},
			"dawn": {"tint": "#ffffff", "light": 0.0},
			"day": {"tint": "#ffffff", "light": 0.0},
			"dusk": {"tint": "#ffffff", "light": 0.0},
		},
		"keys": moments(DEFAULT_HOURS),
		"tone_sets":
		{
			"default": five_tones(DEFAULT_HOURS),
			"summer": five_tones(DEFAULT_HOURS),
			"fall": five_tones(FALL_HOURS),
			"spring": five_tones(FALL_HOURS),
			"winter": hourly(WINTER_TONES, WINTER_HOURS),
			"platinum_daynight": hourly(PLATINUM_TONES, PLATINUM_HOURS),
		},
		"tone_set": NEW_GAME_SET,
	}


## The moments' marks of `hours` (the night's, the evening's, the day's, the
## morning's start), each moment held until the next.
static func moments(hours: Array[int]) -> Array:
	var night := float(hours[0])
	var evening := float(hours[1])
	var day := float(hours[2])
	var morning := float(hours[3])
	return [
		[0.0, "night"],
		[morning, "night"],
		[morning, "dawn"],
		[day, "dawn"],
		[day, "day"],
		[evening, "day"],
		[evening, "dusk"],
		[night, "dusk"],
		[night, "night"],
		[24.0, "night"],
	]


## The five tones set at `hours`, each changing at its hour.
static func five_tones(hours: Array[int]) -> Dictionary:
	return {
		"tones":
		[
			[0.0, DEFAULT_TONES[2]],
			[float(hours[3]), DEFAULT_TONES[4]],
			[float(hours[2]), DEFAULT_TONES[3]],
			[float(hours[1]), DEFAULT_TONES[1]],
			[float(hours[0]), DEFAULT_TONES[0]],
		],
		"keys": moments(hours),
	}


## A tone each hour from `tones`, gliding minute by minute, the moments at
## `hours`.
static func hourly(tones: Array, hours: Array[int]) -> Dictionary:
	var marks := []
	for hour in tones.size():
		marks.append([float(hour), tones[hour]])
	return {"tones": marks, "glide": true, "keys": moments(hours)}
