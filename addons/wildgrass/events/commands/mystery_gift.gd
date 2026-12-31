## Opens the mystery gifts' menu (`Wildgrass.mystery_gifts.open()`), the
## reference's `open_mystery_gift`. The list waits until the player leaves it.
class_name WgEventMysteryGift
extends WgEventCommand


func run(running: _Run) -> bool:
	var events := running.events
	if events.mystery_gifts == null or events.mystery_gifts.screens == null:
		events.report_unsupported("the mystery gifts (no screens)")
		return true
	# Shared with the opening, which may end after this command.
	var ended := [false]
	_open(events.mystery_gifts, ended)
	if not ended[0]:
		running.hold(func() -> bool: return not ended[0])
	return true


func _open(gifts: WgMysteryGiftsService, ended: Array) -> void:
	await gifts.open()
	ended[0] = true
