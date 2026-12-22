## RPG Maker's Name Input Processing for the player (feature 24): the
## naming screen (`naming`), starting with the trainer's name, at most
## `letters` letters, the player's sheet beside it; the name confirmed is the
## trainer's. The list waits until it closes. With `value`, someone else's
## name (a rival's), kept in that story value: `{value:name}` writes it.
class_name WgEventNameInput
extends WgEventCommand

@export var letters := 8
## The story value keeping the name asked; empty: the player's name.
@export var value: StringName = &""
## The name to start with while `value` is unset, and the sheet beside it.
@export var first := ""
@export var sheet: Texture2D


func run(running: _Run) -> bool:
	if value.is_empty():
		running.name_player(letters)
	else:
		running.name_someone(self)
	return true
