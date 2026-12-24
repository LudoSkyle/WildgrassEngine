## The `safari` config (feature 53): the ball a Safari battle throws, how
## often the Bait and the Mud do their other effect, the pictures thrown.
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
