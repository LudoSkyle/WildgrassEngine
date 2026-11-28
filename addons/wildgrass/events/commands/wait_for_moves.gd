## Waits until the routes a command imposed have ended, paths included:
## every one's, or one character's (RPG Maker's
## `wait_character_move_completion`).
class_name WgEventWaitForMoves
extends WgEventCommand

## Every route: -2. Else the character as commands name it: -1 the player,
## 0 this event, else an event of its map.
@export var character := -2


func run(running: _Run) -> bool:
	if character == -2:
		return not bool(running.events.call(&"any_forced_route"))
	var moved := running.character(character)
	return moved == null or not bool(running.events.call(&"is_forced", moved))
