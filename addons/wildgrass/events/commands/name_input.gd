## RPG Maker's Name Input Processing for the player (feature 24): the
## naming screen (`naming`), starting with the trainer's name, at most
## `letters` letters, the player's sheet beside it; the name confirmed is the
## trainer's. The list waits until it closes.
class_name WgEventNameInput
extends WgEventCommand

@export var letters := 8


func run(running: _Run) -> bool:
	running.name_player(letters)
	return true
