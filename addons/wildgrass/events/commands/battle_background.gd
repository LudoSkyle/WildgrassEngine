## RPG Maker's Change Map Settings, its battle background (feature 33): the
## background the battles show until the next warp
## (`Wildgrass.battles.background`); none, the map's again.
class_name WgEventBattleBackground
extends WgEventCommand

@export var background: Texture2D


func run(running: _Run) -> bool:
	var battles: WgBattlesService = running.events.battles
	if battles != null:
		battles.background = background
	return true
