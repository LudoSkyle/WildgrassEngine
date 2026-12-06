## The `options` config: the options shown, in order.
class_name WgOptionsConfig
extends WgConfig

## Option ids; one no option has is skipped.
@export var order: Array[String] = [
	"message_speed", "message_frame", "music_volume", "effects_volume", "cries_volume", "language"
]
