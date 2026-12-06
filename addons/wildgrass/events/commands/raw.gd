## A command the engine has no class for yet, kept as RPG Maker holds it:
## its code and parameters. Running it logs it once and goes on.
class_name WgEventRaw
extends WgEventCommand

@export var code := 0
@export var parameters: Array = []
## What it is, said when it runs (a Studio script: its file to write);
## empty: its code.
@export var about := ""


func run(running: _Run) -> bool:
	running.events.report_unsupported(about if not about.is_empty() else "command %d" % code)
	return true
