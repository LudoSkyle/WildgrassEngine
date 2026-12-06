## RPG Maker's Change Actor Graphic on the player (feature 24): it shows
## `sheet` (none: nothing) until a look is set (`Wildgrass.player_look`).
class_name WgEventPlayerGraphic
extends WgEventCommand

@export var sheet: Texture2D


func run(running: _Run) -> bool:
	var looks := running.events.player_look
	if looks == null:
		running.events.report_unsupported("the player's graphic (no player look)")
	else:
		looks.show_graphic(sheet)
	return true
