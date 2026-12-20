## Awaits a callable of the engine's, holding the list until it ends: the
## work a move used from the party screen does on the map (feature 42),
## run as a common event is, the player held.
class_name WgEventCall
extends WgEventCommand

var callable := Callable()


func run(running: _Run) -> bool:
	if not callable.is_valid():
		return true
	var done := [false]
	var finish := func() -> void:
		await callable.call()
		done[0] = true
	finish.call()
	running.hold(func() -> bool: return not done[0])
	return true
