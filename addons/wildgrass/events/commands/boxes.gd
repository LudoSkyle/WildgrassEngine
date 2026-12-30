## Turns the PC on (`Wildgrass.pc.open()`, feature 37): its boxes, or what the
## player picks when it asks; the reference's `start_pc`. It plays its own
## sounds (`pc_on`, `pc_off`). The list waits until the player leaves it.
class_name WgEventBoxes
extends WgEventCommand


func run(running: _Run) -> bool:
	var events := running.events
	if events.pc == null or events.pc.menu.screens == null:
		events.report_unsupported("the PC's boxes (no screens)")
		return true
	# Shared with the opening, which may end after this command.
	var ended := [false]
	_open(events.pc, ended)
	if not ended[0]:
		running.hold(func() -> bool: return not ended[0])
	return true


func _open(pc: WgPcService, ended: Array) -> void:
	await pc.open()
	ended[0] = true
