## Takes the map's fog's opacity to `opacity` (0 to 1) over `seconds`, in
## RPG Maker's steps: its Change Fog Opacity (206; feature 48). The list
## goes on.
class_name WgEventFogOpacity
extends WgEventCommand

@export_range(0.0, 1.0) var opacity := 1.0
@export var seconds := 0.0


func run(running: _Run) -> bool:
	var overlays: WgOverlaysService = running.events.overlays
	if overlays != null:
		overlays.fade_map_fog(opacity, seconds)
	return true
