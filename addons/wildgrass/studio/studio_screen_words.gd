## Studio's words for events' scripts that open the engine's screens: the
## PC's (feature 37). The script context extends it, through the moves'
## words, its own file being full. The Studio layer's; nothing of the engine
## depends on it.
extends WgScriptContext


## Opens the PC's box screen (`start_pc`), its sounds its own (`pc_on`,
## `pc_off`, Studio's `pcStart` and `pcShutdown`), and waits until it
## closes. Without screens, reported.
func start_pc() -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	if screens == null:
		_unsupported("the PC's boxes (no screens)")
		return
	var screen := screens.open(&"boxes")
	if screen != null and not screen.is_closed():
		await screen.closed
