## RPG Maker's Change Gold (feature 24): money given, or taken (`take`), an
## amount or a variable's value; never below nothing nor above the bag's
## most.
class_name WgEventChangeMoney
extends WgEventCommand

@export var amount := 0
@export var by_variable := false
@export var variable := 0
@export var take := false


func run(running: _Run) -> bool:
	var bag: WgBagService = running.events.bag
	if bag == null:
		running.events.report_unsupported("money (no bag)")
		return true
	var value := (
		int(running.story.value(StringName("variable_%d" % variable))) if by_variable else amount
	)
	bag.add_money(-value if take else value)
	return true
