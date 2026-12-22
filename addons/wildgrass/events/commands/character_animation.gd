## Plays `animation` once on a character (-1 the player, 0 this event, a
## number an event of its map), over the map: RPG Maker's Show Animation
## (207; feature 48). A character missing plays nothing. The list goes on
## at once.
class_name WgEventCharacterAnimation
extends WgEventCommand

@export var character := 0
@export var animation: WgBattleAnimation


func run(running: _Run) -> bool:
	var overlays: WgOverlaysService = running.events.overlays
	var walker := running.character(character)
	if overlays != null and walker != null:
		overlays.animate(walker, animation)
	return true
