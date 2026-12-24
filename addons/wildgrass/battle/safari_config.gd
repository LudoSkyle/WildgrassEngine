## The `safari` config (feature 53): the ball a Safari battle throws, how
## often the Bait and the Mud do their other effect, the pictures thrown;
## what a visit gives and where it ends (`Wildgrass.safari`).
class_name WgSafariConfig
extends WgConfig

## The item a Safari battle throws, from the bag.
@export var ball := "safari_ball"
## How often the Bait also makes the Pokémon readier to flee, and the Mud
## also makes it harder to catch: 0 to 1.
@export_range(0.0, 1.0) var side_effect_chance := 0.9
## The Bait's and the Mud's pictures as they fly, their frames one under
## the other, each as wide as high; empty: a plain round shape.
@export var bait_picture := ""
@export var mud_picture := ""
## What a visit gives when it is told nothing: Safari Balls, and steps (0:
## no limit).
@export_range(0, 999) var balls := 30
@export_range(0, 99999) var steps := 500
## Where the end of a visit sends the player: a map's id and a cell of it;
## empty: they stay.
@export var exit_map := ""
@export var exit_cell := Vector2i.ZERO
## What is said as it ends; empty: nothing.
@export var end_text := "wg.safari.over"
## A story value at `mode_number` during a visit, 0 after it. Set there by
## the game with no visit: every wild battle is a Safari one, no ball given,
## no step counted, no end; empty: none.
@export var mode_variable := ""
@export var mode_number := 5
