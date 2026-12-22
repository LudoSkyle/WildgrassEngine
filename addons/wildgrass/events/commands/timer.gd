## RPG Maker's Control Timer: starts the timer on `seconds`, or stops it
## (`start` false), its value kept. See `WgEventsService.values`.
class_name WgEventTimer
extends WgEventCommand

@export var start := true
@export var seconds := 0


func run(running: _Run) -> bool:
	if start:
		running.events.values.start_timer(seconds)
	else:
		running.events.values.stop_timer()
	return true
