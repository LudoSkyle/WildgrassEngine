## The `ride` config (feature 36): surfing and the bikes. The engine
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
## A story condition: while it holds, the player pushed by a current
## (rapids) turns a quarter left at each cell. Empty: never (the
## reference's switch 54 off).
@export var current_turns := ""
## A story condition: where a bike may be ridden. A warp onto a map where it
## fails gets the player off its bike, unless `held`. Empty: anywhere.
@export var bike_condition := ""
## Each bike (`bike`, `acro_bike`) -> a story flag on while the player rides
## it; a script setting it gets the player on or off it (the reference's
## switches 23 and 17).
@export var bike_flags: Dictionary[String, String] = {}
## A story flag that is `held`: set, the player stays on its bike (the
## reference's switch 76). Empty: none.
@export var held_flag := ""
## The common event run when the player falls through a hole (tile data
## `hole`); 0: none falls.
@export var hole_event := 0
## Each map with holes -> where they lead: [the map below, x offset, y
## offset]; the player falls onto its cell there moved by the offset
## (`WgRideService.hole_warp()`, the reference's `FALLING_HOLES`). A map is
## its id, or its number in the `map` config's `numbers`.
@export var hole_warps: Dictionary[String, Array] = {}
## A player stepping slower than this, in cells a second, onto a cracked
## floor that becomes a hole falls; a hole already one, at any pace.
@export var hole_pace := 15.0
## Each ride's pace, in cells a second (the reference's speeds 4, 5, 4);
## running does nothing while riding. A ride left out walks.
@export var paces: Dictionary[String, float] = {"surf": 7.5, "bike": 15.0, "acro_bike": 7.5}
## Each ride's hold before a step, in seconds: a shorter tap only turns (the
## reference's 6, 5 and 6 frames). A ride left out keeps the movement's.
@export var hold_seconds: Dictionary[String, float] = {"surf": 0.1, "bike": 0.083, "acro_bike": 0.1}
## The surfing player's picture moves by these game pixels, one value every
## `bob_seconds`, over and over; empty: still.
@export var surf_bob: Array[int] = [1, 1, 0, 0, 0, -1, -1, 0, 0, 0]
@export var bob_seconds := 0.1
## The Acro Bike (the movement's `run` action held, the reference's B): the
## player rears up onto its back wheel, or comes down, in this many seconds,
## held still meanwhile (the reference's four drawings of 6 frames).
@export var wheelie_seconds := 0.4
## Held still in a wheelie this long, it hops in place (35 frames).
@export var hop_wait := 0.583
## Hopping, it waits this long on the ground before the next hop (5
## frames); on a hop spot (tile data `hop`), the same.
@export var hop_every := 0.083
## How long a hop lasts in the air, by the cells it goes: in place, one,
## two over a ledge (the reference's 12, 14 and 16 frames).
@export var hop_seconds: Array[float] = [0.2, 0.233, 0.267]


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
	for kind: String in paces.keys():
		if paces[kind] <= 0.0:
			problems.append("paces.%s must be above 0, got %s; left out" % [kind, paces[kind]])
			paces.erase(kind)
	for kind: String in hold_seconds.keys():
		if hold_seconds[kind] < 0.0:
			problems.append(
				"hold_seconds.%s cannot be negative, got %s; left out" % [kind, hold_seconds[kind]]
			)
			hold_seconds.erase(kind)
	for kind: String in bike_flags.keys():
		if kind not in ["bike", "acro_bike"] or bike_flags[kind].is_empty():
			problems.append("bike_flags.%s: no bike or no flag; left out" % kind)
			bike_flags.erase(kind)
	for map: String in hole_warps.keys():
		var below: Array = hole_warps[map]
		if (
			below.size() != 3
			or not (below[0] is String or below[0] is float or below[0] is int)
			or not (below[1] is float or below[1] is int)
			or not (below[2] is float or below[2] is int)
		):
			problems.append("hole_warps.%s wants [map, x offset, y offset]; left out" % map)
			hole_warps.erase(map)
	if hole_event < 0:
		problems.append("hole_event must be 0 or more, got %d; using 0" % hole_event)
		hole_event = 0
	if wheelie_seconds < 0.0 or hop_wait < 0.0 or hop_every < 0.0:
		var times := [wheelie_seconds, hop_wait, hop_every]
		problems.append("wheelie_seconds, hop_wait, hop_every %s: a negative one is 0" % [times])
		wheelie_seconds = maxf(wheelie_seconds, 0.0)
		hop_wait = maxf(hop_wait, 0.0)
		hop_every = maxf(hop_every, 0.0)
	if hop_seconds.size() != 3 or hop_seconds.min() <= 0.0:
		problems.append(
			"hop_seconds wants three times above 0, got %s; using the reference's" % [hop_seconds]
		)
		hop_seconds = [0.2, 0.233, 0.267]
	if bob_seconds <= 0.0:
		problems.append("bob_seconds must be above 0, got %s; using 0.1" % bob_seconds)
		bob_seconds = 0.1
	return problems
