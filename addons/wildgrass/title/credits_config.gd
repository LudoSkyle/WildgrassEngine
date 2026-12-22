## The `credits` config: what the `credits` screen shows, in the
## reference's order: a splash image, the project's chief, its leaders two
## by two, then the text scrolling up. Empty, a part is left out; the
## default shows nothing. Each text is a label of the game, or plain text.
class_name WgCreditsConfig
extends WgConfig

## The text that scrolls, a line each, centred. A line opening with `#`,
## `##` or `###` and a space is a title of the first, second or third kind
## (more `#` count as three); a line with ` || ` is two columns, the left
## part ending a little left of the middle, the right one starting a little
## right of it. An empty line keeps its height.
@export_multiline var text := ""
## Each line's height, in pixels, and the scroll's speed, in pixels a
## second.
@export var line_height := 16
@export var speed := 30.0
## The image shown first, zooming in and out (a path); empty: none.
@export var splash := ""
## The music started as the credits open; empty: the one playing stops.
@export var music: StringName = &""
## The project's chief: a title over a name, in the middle.
@export var chief_title := ""
@export var chief_name := ""
## The leaders, each `{"title": …, "name": …}`, shown two by two: the
## first above the middle, the second below it, `leader_spacing` pixels
## away from it.
@export var leaders: Array[Dictionary] = []
@export var leader_spacing := 48


## True if there is something to show.
func has_any() -> bool:
	return not (
		text.is_empty()
		and splash.is_empty()
		and chief_title.is_empty()
		and chief_name.is_empty()
		and leaders.is_empty()
	)


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if line_height < 1:
		problems.append("line_height must be 1 or more, got %d; using 16" % line_height)
		line_height = 16
	if speed <= 0.0:
		problems.append("speed must be more than 0, got %s; using 30" % speed)
		speed = 30.0
	return problems
