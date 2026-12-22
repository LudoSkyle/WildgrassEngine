## RPG Maker's Call Save Screen: opens the `save` screen, even while saving
## is shut (`save_disabled`), as the reference; the list waits until it
## closes.
class_name WgEventOpenSave
extends WgEventCommand


func run(running: _Run) -> bool:
	var events := running.events
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		events.report_unsupported("the save screen (no screens)")
		return true
	var screen := screens.open(&"save")
	if screen != null:
		# Held weakly: the screen is freed once closed.
		var shown: WeakRef = weakref(screen)
		running.hold(
			func() -> bool:
				var open := shown.get_ref() as WgScreen
				return open != null and not open.is_closed()
		)
	return true
