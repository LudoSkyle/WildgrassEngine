## Opens the PC's box screen (screen `boxes`, feature 37): the reference's
## `start_pc`. Its sounds are the screen's own (`pc_on`, `pc_off`). The list
## waits until it closes.
class_name WgEventBoxes
extends WgEventCommand


func run(running: _Run) -> bool:
	var events := running.events
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		events.report_unsupported("the PC's boxes (no screens)")
		return true
	var screen := screens.open(&"boxes")
	if screen != null:
		# Held weakly: the screen is freed once closed.
		var shown: WeakRef = weakref(screen)
		running.hold(
			func() -> bool:
				var open := shown.get_ref() as WgScreen
				return open != null and not open.is_closed()
		)
	return true
