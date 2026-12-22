## RPG Maker's Change Transparent Flag: the player is not drawn (`on`), or
## drawn again (`Wildgrass.player_look.transparent`, saved). It walks and
## meets events as ever.
class_name WgEventPlayerTransparent
extends WgEventCommand

@export var on := true


func run(running: _Run) -> bool:
	var looks: WgPlayerLookService = running.events.player_look
	if looks == null:
		running.events.report_unsupported("the player's transparency (no player look)")
		return true
	looks.set_transparent(on)
	return true
