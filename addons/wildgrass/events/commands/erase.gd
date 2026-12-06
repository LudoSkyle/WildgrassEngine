## Removes the event running the list until its map is built again.
class_name WgEventErase
extends WgEventCommand


func run(running: _Run) -> bool:
	if running.event != null:
		running.events.erase(running.event)
	running.index += 1
	return false
