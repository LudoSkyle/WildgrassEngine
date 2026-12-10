## The `ride` config (feature 36): what starts and ends surfing. The engine
## gives the state, the moments and the commands; the game's common events
## say and show the rest (Studio's 9 and 10). The defaults start nothing:
## water is a wall until a game names its event.
class_name WgRideConfig
extends WgConfig

## The common event run when the player may start surfing: the action key
## facing water, or walking into it while `surf_on_bump` holds; 0: none.
@export var surf_event := 0
## The common event run when the player, surfing, walks into land it may
## stand on, the way onto it opened; 0: the engine lands by itself.
@export var land_event := 0
## Each `water_event` tile data (`waterfall`, `whirlpool`…) -> the common
## event a swimmer walking into that cell runs.
@export var water_events: Dictionary[String, int] = {}
## A story condition: while it holds, walking into water runs `surf_event`
## as the action key does. Empty: never (the reference's switch 4 off).
@export var surf_on_bump := ""


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if surf_event < 0:
		problems.append("surf_event must be 0 or more, got %d; using 0" % surf_event)
		surf_event = 0
	if land_event < 0:
		problems.append("land_event must be 0 or more, got %d; using 0" % land_event)
		land_event = 0
	for kind: String in water_events.keys():
		if water_events[kind] <= 0:
			problems.append(
				"water_events.%s must be 1 or more, got %d; left out" % [kind, water_events[kind]]
			)
			water_events.erase(kind)
	return problems
