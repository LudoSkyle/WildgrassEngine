## A Safari Zone's gate (feature 53): enters a visit, `balls` Safari Balls
## given and `steps` steps to walk (0: no limit; below 0, the `safari`
## config's), or leaves the one under way, the balls left taken back. The
## list goes on at once: the price before and the warp after are its other
## commands'.
class_name WgEventSafari
extends WgEventCommand

enum Action {
	ENTER,
	LEAVE,
}

@export var action := Action.ENTER
@export var balls := -1
@export var steps := -1


func run(running: _Run) -> bool:
	var safari := running.events.safari
	if safari == null:
		running.events.report_unsupported("the Safari (no safari service)")
	elif action == Action.ENTER:
		safari.enter(balls, steps)
	else:
		safari.leave()
	return true
