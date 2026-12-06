## Leaves the loop it is in.
class_name WgEventBreak
extends WgEventCommand


func run(running: _Run) -> bool:
	running.flow.leave_loop(indent)
	return true
