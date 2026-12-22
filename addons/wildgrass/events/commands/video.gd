## Plays a video (screen `video`, feature 51): the reference's movie scene.
## The list waits until it closes: at its end, or stopped by a key after
## `skip_after` seconds.
class_name WgEventVideo
extends WgEventCommand

## The video: an `.ogv` (Ogg Theora, which Godot plays with nothing
## added), or any `VideoStream` an addon gives.
@export var video: VideoStream
## Seconds before the confirm key, the cancel key or a left click stops
## it; below 0, never.
@export var skip_after := -1.0
## Drawn without smoothing.
@export var pixelated := false


func run(running: _Run) -> bool:
	var events := running.events
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		events.report_unsupported("a video (no screens)")
		return true
	var screen := screens.open(
		&"video", {"video": video, "skip_after": skip_after, "pixelated": pixelated}
	)
	if screen != null:
		# Held weakly: the screen is freed once closed.
		var shown: WeakRef = weakref(screen)
		running.hold(
			func() -> bool:
				var open := shown.get_ref() as WgScreen
				return open != null and not open.is_closed()
		)
	return true
