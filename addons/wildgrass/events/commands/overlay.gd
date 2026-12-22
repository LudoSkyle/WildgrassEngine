## Starts the overlay `preset` of the `overlays` config, in place of the one
## before; none (empty): takes it off (feature 48). The list goes on.
class_name WgEventOverlay
extends WgEventCommand

@export var preset := &""


func run(running: _Run) -> bool:
	var overlays: WgOverlaysService = running.events.overlays
	if overlays == null:
		return true
	if preset.is_empty():
		overlays.stop()
	else:
		overlays.start(preset)
	return true
