## The `quest_banner` config (feature 7): how the banner tells over the map
## that a quest started, finished or failed. The defaults are the
## reference's, with no picture.
class_name WgQuestBannerConfig
extends WgConfig

## How it tells: `lines`, the reference's, a line per quest sliding in from
## the left; `window`, a window per quest, its words then the quest's name,
## sliding down at the top, staying and sliding back up, one after another.
@export var style := "lines"
## The picture behind each line; empty: a panel of Godot's theme.
@export var background := ""
## The colour of the words before the quest's name, by state (`started`,
## `finished`, `failed`): `"#rrggbb"`; white if none. Their shadow, a pixel
## down and right, by state; none if none.
@export var colors: Dictionary = {}
@export var shadows: Dictionary = {}
## The quest's name's colour and shadow (empty: none).
@export var name_color := "#ffffff"
@export var name_shadow := ""
## The font of its lines (a font resource, or a `.ttf`, `.otf`, `.woff`
## file) and its size; empty or 0: the theme's.
@export var font := ""
@export var font_size := 0
## A font file drawn as pixels: no antialiasing, at `font_size` scaled by
## whole steps.
@export var pixel_font := false
## The sound role played as the first line of a burst shows (feature 15).
@export var sound := "quest_progression"
## Where the first line stands, how far below each next one, and the gap
## between the words and the quest's name, in pixels.
@export var top := 34
@export var spacing := 24
@export var gap := 4
## The words' and the name's distance from the top of their line.
@export var text_top := 3


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in ["colors", "shadows"]:
		var by_state: Dictionary = get(field)
		for state: Variant in by_state.keys():
			if not str(state) in ["started", "finished", "failed"]:
				problems.append("%s: no state '%s'; left out" % [field, state])
				by_state.erase(state)
			elif not Color.html_is_valid(str(by_state[state])):
				problems.append("%s: '%s' is not a colour; left out" % [field, by_state[state]])
				by_state.erase(state)
	if not Color.html_is_valid(name_color):
		problems.append("name_color: '%s' is not a colour; using white" % name_color)
		name_color = "#ffffff"
	if not name_shadow.is_empty() and not Color.html_is_valid(name_shadow):
		problems.append("name_shadow: '%s' is not a colour; left out" % name_shadow)
		name_shadow = ""
	if not style in ["lines", "window"]:
		problems.append("style: no style '%s'; using lines" % style)
		style = "lines"
	if spacing < 1:
		problems.append("spacing must be 1 or more, got %d; using 24" % spacing)
		spacing = 24
	return problems
