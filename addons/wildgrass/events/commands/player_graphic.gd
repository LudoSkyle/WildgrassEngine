## RPG Maker's Change Actor Graphic on the player (feature 24): it shows
## `sheet` (none: nothing) until a look is set (`Wildgrass.player_look`).
class_name WgEventPlayerGraphic
extends WgEventCommand

@export var sheet: Texture2D


func run(running: _Run) -> bool:
	var looks: Object = running.events.get(&"player_look")
	if looks == null:
		running.unsupported("the player's graphic (no player look)")
	else:
		looks.call(&"show_graphic", sheet)
	return true
