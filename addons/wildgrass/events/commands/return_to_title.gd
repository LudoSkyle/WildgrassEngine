## Back to the title (RPG Maker's Return to Title Screen): ends the list,
## then the game goes back to its title (`Wildgrass.title.back()`).
class_name WgEventReturnToTitle
extends WgEventCommand


func run(running: _Run) -> bool:
	running.finish()
	var title: WgTitleService = running.events.title
	if title == null:
		running.events.report_unsupported("back to the title (no title)")
	else:
		title.back()
	return true
