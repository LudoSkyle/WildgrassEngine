## The `movement` config: paces, jumps, the swamp, the tap that turns, input
## actions.
class_name WgMovementConfig
extends WgConfig

const DEFAULT_LENGTHS: Dictionary[String, float] = {
	"walk_pace": 4.0,
	"run_pace": 8.0,
	"jump_pace": 5.0,
	"jump_height": 8.0,
}
const DEFAULT_ACTIONS: Dictionary[String, String] = {
	"up": "ui_up",
	"down": "ui_down",
	"left": "ui_left",
	"right": "ui_right",
	"run": "run",
	"interact": "ui_accept",
	"menu": "menu",
	"shortcuts": "ui_focus_prev",
}

## Walking pace, in cells per second.
@export var walk_pace := 4.0
## Running pace, in cells per second.
@export var run_pace := 8.0
## A story condition the player runs only while it holds (the reference's
## running shoes, given by a script); empty: always.
@export var run_condition := ""
## Pace of a ledge jump, two cells long, in cells per second.
@export var jump_pace := 5.0
## Height of a jump's arc, in game pixels.
@export var jump_height := 8.0
## Paces in a swamp, in cells per second, by its depth (its cell's tile
## data `swamp`): the border's, 1, then the deep swamp's, 2, running or
## not. A walker's legs keep the pace it would have out of it.
@export var swamp_paces: Array[float] = [2.0, 1.0]
## A step on stairs (the tile data `stairs`, MVE-133) goes at this share of
## its pace; 1: not slowed.
@export var stairs_factor := 1.0
## A pace at or below it is not slowed on stairs.
@export var stairs_slowest := 0.0
## The chance that a step into the deep swamp leaves the player stuck.
@export_range(0.0, 1.0) var swamp_stuck_chance := 0.5
## How many turns free the player stuck, picked between `x` and `y`: each
## a direction pressed that it does not face, which only turns it.
@export var swamp_stuck_turns := Vector2i(4, 7)
## How fast a walker's drawings go as its pace goes: [pace, drawings a
## second] pairs, by pace, read between them (beyond the ends, the nearest
## end's). Empty: each sprite's own speed at the walk pace, sped up with the
## pace (twice the pace, twice as fast).
@export var cadence: Array = []
## How long a direction must be held, from a standstill, before walking.
@export var hold_seconds := 0.12
## Characters do not move by themselves while a screen is open, a warp runs,
## or the player is held by an interaction.
@export var still_during_dialogue := true
## Seconds a scripted walk waits for a cell before giving up.
@export var patience := 2.0
## Cells a path search visits at most.
@export var path_cells := 400
## The particle a jump's landing shows (the reference's dust), unless its
## cell's tile data `landing_particle` names another; empty: none.
@export var landing_particle := ""
## The shadow under every walker, at rest and in the air (the reference's
## character shadows): a picture's path, its first cell shown (`shadow_grid`
## cells across and down), its bottom centre `shadow_drop` pixels under the
## walker's ground line. Read as a map is built, while the story's
## `shadow_flag` is on (empty: always). Empty: none; a walker shows only its
## own `Shadow` node, in the air.
@export var shadow := ""
@export var shadow_flag: StringName = &""
@export var shadow_grid := Vector2i.ONE
@export var shadow_drop := 0.0
## Input map action of each direction, of running, of interacting, of the
## pause menu and of the registered items' shortcuts (Studio's Y). Unset
## keys keep theirs; an empty one is no key.
@export var actions: Dictionary[String, String] = DEFAULT_ACTIONS.duplicate()


## The pace in a swamp `depth` deep (1, its border; 2, deep); 0 out of
## one, or for a depth `swamp_paces` does not give.
func swamp_pace(depth: int) -> float:
	return swamp_paces[depth - 1] if depth > 0 and depth <= swamp_paces.size() else 0.0


## Drawings a second at `pace` as `cadence` says; 0 with no cadence.
func drawings_at(pace: float) -> float:
	if cadence.is_empty():
		return 0.0
	if pace <= cadence[0][0]:
		return cadence[0][1]
	for index in range(1, cadence.size()):
		if pace <= cadence[index][0]:
			var low: Array = cadence[index - 1]
			var high: Array = cadence[index]
			return lerpf(low[1], high[1], (pace - low[0]) / (high[0] - low[0]))
	return cadence.back()[1]


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for field: String in DEFAULT_LENGTHS:
		var value: float = get(field)
		if value <= 0.0:
			problems.append(
				"%s must be positive, got %s; using %s" % [field, value, DEFAULT_LENGTHS[field]]
			)
			set(field, DEFAULT_LENGTHS[field])
	if patience < 0.0:
		problems.append("patience cannot be negative, got %s; using 2" % patience)
		patience = 2.0
	if path_cells <= 0:
		problems.append("path_cells must be positive, got %s; using 400" % path_cells)
		path_cells = 400
	if hold_seconds < 0.0:
		problems.append("hold_seconds cannot be negative, got %s; using 0.12" % hold_seconds)
		hold_seconds = 0.12
	for index in swamp_paces.size():
		if swamp_paces[index] <= 0.0:
			problems.append(
				"swamp_paces: %s must be positive; using the walk pace" % swamp_paces[index]
			)
			swamp_paces[index] = walk_pace
	if stairs_factor <= 0.0:
		problems.append("stairs_factor must be positive, got %s; using 1" % stairs_factor)
		stairs_factor = 1.0
	if swamp_stuck_chance < 0.0 or swamp_stuck_chance > 1.0:
		problems.append("swamp_stuck_chance must be 0 to 1, got %s" % swamp_stuck_chance)
		swamp_stuck_chance = clampf(swamp_stuck_chance, 0.0, 1.0)
	if swamp_stuck_turns.x < 0 or swamp_stuck_turns.y < swamp_stuck_turns.x:
		problems.append(
			"swamp_stuck_turns: %s is no fewest and most, 0 or more" % swamp_stuck_turns
		)
		swamp_stuck_turns = Vector2i(4, 7)
	if shadow_grid.x < 1 or shadow_grid.y < 1:
		problems.append("shadow_grid: %s must be 1 or more across and down" % shadow_grid)
		shadow_grid = Vector2i.ONE
	var kept: Array = []
	for pair: Variant in cadence:
		if (
			pair is Array
			and (pair as Array).size() == 2
			and float(pair[0]) > 0.0
			and float(pair[1]) > 0.0
		):
			kept.append([float(pair[0]), float(pair[1])])
		else:
			problems.append(
				"cadence: %s is no [pace, drawings a second] pair, both positive" % [pair]
			)
	kept.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	cadence = kept
	for key: String in actions.keys():
		if not DEFAULT_ACTIONS.has(key):
			problems.append("actions: unknown key '%s'" % key)
			actions.erase(key)
	for key: String in DEFAULT_ACTIONS:
		if not actions.has(key):
			actions[key] = DEFAULT_ACTIONS[key]
	return problems
