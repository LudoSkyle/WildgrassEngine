## Shows a copy of `fog` as the map's fog (null: none), until the player
## leaves the map: RPG Maker's Change Map Settings, its fog (204 kind 1;
## feature 48). The list goes on.
class_name WgEventMapFog
extends WgEventCommand

@export var fog: WgOverlay


func run(running: _Run) -> bool:
	var overlays: WgOverlaysService = running.events.overlays
	if overlays != null:
		overlays.set_map_fog(fog.duplicate() as WgOverlay if fog != null else null)
	return true
