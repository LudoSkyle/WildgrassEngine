## RPG Maker's Change Items: the bag receives `amount` of `item`, or variable
## `variable`'s value when `by_variable` (`bag.receive()`, its jingle), or
## loses it (`take`); a value below 0 goes the other way. More taken than
## held takes them all; more given than the bag holds gives none.
class_name WgEventChangeItems
extends WgEventCommand

@export var item: StringName = &""
@export var amount := 1
@export var by_variable := false
@export var variable := 0
@export var take := false


func run(running: _Run) -> bool:
	var bag: WgBagService = running.events.bag
	if bag == null:
		running.events.report_unsupported("items (no bag)")
		return true
	var value := (
		int(running.story.value(StringName("variable_%d" % variable))) if by_variable else amount
	)
	if take:
		value = -value
	if value > 0:
		bag.receive(item, value)
	elif value < 0:
		var held := bag.count(item)
		if held > 0:
			bag.remove(item, mini(-value, held))
	return true
