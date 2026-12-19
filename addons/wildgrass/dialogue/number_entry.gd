## The number `ask_number()` asks, as the box's keys move it (feature 4):
## a whole value at a time, or a digit at a time.
extends RefCounted

## What a key did.
enum Outcome {
	NONE,
	MOVED,
	CONFIRMED,
	CANCELLED,
}

var low := 0
var high := 0
var default := 0
var value := 0
## True while entered a digit at a time.
var by_digit := false
## How many places the number has: the longest of its lowest and highest,
## a sign a place.
var digits := 1
## The place chosen, a digit at a time: 0 the units, 1 the tens…
var digit := 0
var can_cancel := true


## Starts on `asked` (`{"min", "max", "default"}`). A digit at a time only
## for a range of no number below 0: else the whole value.
func start(asked: Dictionary, wants_digits: bool, cancels: bool) -> void:
	low = asked["min"]
	high = asked["max"]
	default = asked["default"]
	value = default
	can_cancel = cancels
	by_digit = wants_digits and low >= 0
	digits = maxi(str(high).length(), str(low).length())
	digit = 0


## Acts on `key` (`up`, `down`, `left`, `right`, `confirm`, `cancel`).
func press(key: String) -> Outcome:
	match key:
		"confirm":
			return Outcome.CONFIRMED
		"cancel":
			if can_cancel:
				return Outcome.CANCELLED
			if not by_digit:
				return Outcome.NONE
			value = default
		"up":
			_move(1)
		"down":
			_move(-1)
		"left":
			_move_side(-1)
		"right":
			_move_side(1)
		_:
			return Outcome.NONE
	return Outcome.MOVED


## The places of the number, the highest first, `blank` for each before its
## first digit.
func places(blank: String) -> Array[String]:
	var written := str(value)
	var shown: Array[String] = []
	for index in digits:
		var at := index - (digits - written.length())
		shown.append(written[at] if at >= 0 else blank)
	return shown


## The index in `places()` of the place chosen.
func chosen() -> int:
	return digits - 1 - digit


## Up and down: by one, wrapping round the range; a digit at a time, by
## the chosen place, held within it.
func _move(step: int) -> void:
	if by_digit:
		value = clampi(value + step * int(pow(10, digit)), low, high)
	else:
		value = low + posmod(value + step - low, high - low + 1)


## Right and left: by ten, wrapping round the range; a digit at a time,
## the place to the right or left, held within the number.
func _move_side(step: int) -> void:
	if by_digit:
		digit = clampi(digit - step, 0, digits - 1)
	else:
		value = low + posmod(value + step * 10 - low, high - low + 1)


## Writes the number: whole in `whole`, or a place a `Label` of `row`
## (a row of one at first), each a digit or 0, the chosen one in `chosen_color`.
func write(whole: Label, row: Container, chosen_color: Color) -> void:
	if whole != null:
		whole.visible = not by_digit
		whole.text = str(value)
	if row != null:
		row.visible = by_digit
	if not by_digit:
		return
	var shown := places("0")
	var cells := row.get_children()
	for index in range(cells.size() - 1, shown.size() - 1, -1):
		var extra := cells[index]
		row.remove_child(extra)
		extra.queue_free()
	for index in range(cells.size(), shown.size()):
		row.add_child(cells[0].duplicate())
	for index in shown.size():
		var cell := row.get_child(index) as Label
		cell.text = shown[index]
		if index == chosen():
			cell.add_theme_color_override(&"font_color", chosen_color)
		else:
			cell.remove_theme_color_override(&"font_color")
