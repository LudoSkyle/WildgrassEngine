## Shows `picture` as the map's panorama (null: none), until the player
## leaves the map: RPG Maker's Change Map Settings, its panorama (204 kind
## 0; feature 48). The list goes on.
class_name WgEventPanorama
extends WgEventCommand

@export var picture: Texture2D


func run(running: _Run) -> bool:
	var overlays: WgOverlaysService = running.events.overlays
	if overlays != null:
		overlays.set_panorama(picture)
	return true
