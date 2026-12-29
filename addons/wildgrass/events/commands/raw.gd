## A command the engine has no class for yet, kept as RPG Maker holds it:
## its code and parameters. Running it does what the game gave for its code
## (`Wildgrass.events.add_command()`), else logs it once; the list goes on.
class_name WgEventRaw
extends WgEventCommand

@export var code := 0
@export var parameters: Array = []
## What it is, said when it runs (a Studio script: its file to write);
## empty: its code.
@export var about := ""


func run(running: _Run) -> bool:
	# A script to write has its own way: its file.
	var given := running.events.command_of(code) if about.is_empty() else Callable()
	if not given.is_valid():
		running.events.report_unsupported(about if not about.is_empty() else "command %d" % code)
		return true
	var done := [false]
	var play := func() -> void:
		await given.call(running, parameters.duplicate(true))
		done[0] = true
	play.call()
	# Its object freed as it waits, it never ends: the list goes on.
	running.hold(func() -> bool: return not done[0] and given.is_valid())
	return true
