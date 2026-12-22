## RPG Maker's Call Menu Screen: opens the pause menu, even shut (as the
## reference, a list's call goes past `menu_disabled`); the list waits until
## it closes. A screen already open keeps it shut: the list goes on.
class_name WgEventOpenMenu
extends WgEventCommand


func run(running: _Run) -> bool:
	var menu := running.events.walkers.menu if running.events.walkers != null else null
	if menu == null:
		running.events.report_unsupported("the menu (no menu service)")
		return true
	var screen := menu.open(true)
	if screen != null:
		# Held weakly: the screen is freed once closed.
		var shown: WeakRef = weakref(screen)
		running.hold(
			func() -> bool:
				var open := shown.get_ref() as WgScreen
				return open != null and not open.is_closed()
		)
	return true
