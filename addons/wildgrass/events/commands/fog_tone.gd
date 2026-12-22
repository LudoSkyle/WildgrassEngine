## Tones the map's fog toward `tone` (red, green, blue -255 to 255, gray 0
## to 255) over `seconds`, in RPG Maker's steps: its Change Fog Color Tone
## (205; feature 48). The list goes on.
class_name WgEventFogTone
extends WgEventCommand

@export var tone := Vector4.ZERO
@export var seconds := 0.0


func run(running: _Run) -> bool:
	var overlays: WgOverlaysService = running.events.overlays
	if overlays != null:
		overlays.tone_map_fog(tone, seconds)
	return true
