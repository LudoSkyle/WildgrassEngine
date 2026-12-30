## The number a message asks (`ask_number()`, feature 4): shown beside the
## frame, entered whole or a digit at a time (`_NumberEntry`), its cost at its
## right, then answered or cancelled. Each takes the box; it holds nothing.
extends RefCounted

const _NumberEntry := preload("res://addons/wildgrass/dialogue/number_entry.gd")
const _Layout := preload("res://addons/wildgrass/dialogue/message_layout.gd")


## Starts the entry in the question's range and shows the number; no number
## asked, null answered, when the box has none.
static func open(box: WgMessageBox) -> void:
	if box._number == null:
		box.dialogue.log.error(&"dialogue", "%s: no number to ask in" % box.name)
		answer(box, null)
		return
	if box.number_by_digit and int(box._range["min"]) < 0:
		box.dialogue.log.warn(
			&"dialogue", "a number below 0 is entered whole, not a digit at a time"
		)
	box.state = WgMessageBox.State.NUMBER
	box._entry.start(box._range, box.number_by_digit, box._options.get("can_cancel", true))
	box._show_number()
	box._number.show()
	box._show_cost()


## A key while a number is asked: confirm, cancel, up and down, left and
## right, as `_NumberEntry` takes them. True if the key is one of those.
static func press(box: WgMessageBox, event: InputEvent) -> bool:
	for key: String in ["confirm", "cancel", "up", "down", "left", "right"]:
		if not box.dialogue.is_action(event, key):
			continue
		match box._entry.press(key):
			_NumberEntry.Outcome.CONFIRMED:
				answer(box, box._entry.value)
			_NumberEntry.Outcome.CANCELLED:
				answer(box, null)
			_NumberEntry.Outcome.MOVED:
				box._show_number()
				box._show_cost()
		return true
	return false


## Against the frame's right edge: above it, below when the box is at the
## top; its cost at its right when shown.
static func place(box: WgMessageBox) -> void:
	_Layout.beside(box, box._number)
	var cost := box._cost
	if cost != null and cost.visible:
		_Layout.beside(box, cost)
		box._number.position.x = cost.position.x - box._number.size.x


## The number × the question's `cost`, as money, when it gives one; the
## number placed again, its cost's width changed.
static func show_cost(box: WgMessageBox) -> void:
	var cost := box._cost
	if cost != null:
		cost.visible = box._options.has("cost")
		if cost.visible and box._cost_amount != null and box.services != null:
			var amount: int = box._entry.value * int(box._options["cost"])
			box._cost_amount.text = box.services.texts.label(
				str(box._options.get("cost_text", box.money_amount_text)), {"money": amount}
			)
	if box.arrange:
		box._place_number()


## The number and its cost hidden, `value` answered: the number, or null
## when cancelled.
static func answer(box: WgMessageBox, value: Variant) -> void:
	box.state = WgMessageBox.State.IDLE
	if box._number != null:
		box._number.hide()
	if box._cost != null:
		box._cost.hide()
	box.dialogue._message_done(value)
