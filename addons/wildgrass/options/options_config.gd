## The `options` config: the options shown, in order, and the message
## speeds.
class_name WgOptionsConfig
extends WgConfig

const DEFAULT_SPEEDS: Array[float] = [0.5, 1.0, 2.0]

## Option ids; one no option has is skipped.
@export var order: Array[String] = [
	"message_speed",
	"message_frame",
	"battle_style",
	"menu_style",
	"music_volume",
	"effects_volume",
	"cries_volume",
	"language",
	"autosave",
	"controls"
]
## How fast each value of `message_speed` writes, times the `dialogue`
## config's letters per second, the slowest first: its values are 1 to
## their count.
@export var message_speeds: Array[float] = DEFAULT_SPEEDS.duplicate()
## The `message_speed` a player starts with, 1 for the first speed.
@export var message_speed := 2
## The pause menus a player picks from (`menu_style`), each
## `{"name": its words, "scene": the menu's scene}`, the first the one a
## player starts with; fewer than two: no option.
@export var menu_styles: Array = []


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var positive := not message_speeds.is_empty()
	for speed in message_speeds:
		positive = positive and speed > 0.0
	if not positive:
		problems.append(
			(
				"message_speeds must be positive numbers, got %s; using %s"
				% [message_speeds, DEFAULT_SPEEDS]
			)
		)
		message_speeds = DEFAULT_SPEEDS.duplicate()
	if message_speed < 1 or message_speed > message_speeds.size():
		var kept := clampi(message_speed, 1, message_speeds.size())
		problems.append(
			(
				"message_speed must be 1 to %d, got %d; using %d"
				% [message_speeds.size(), message_speed, kept]
			)
		)
		message_speed = kept
	var styles: Array = []
	for style: Variant in menu_styles:
		if style is Dictionary and not str((style as Dictionary).get("scene", "")).is_empty():
			styles.append(style)
		else:
			problems.append("a menu style needs a scene, got %s; skipped" % [style])
	menu_styles = styles
	return problems
