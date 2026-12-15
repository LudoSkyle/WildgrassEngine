## The `reflections` config: how a walker's reflection in water looks.
class_name WgReflectionsConfig
extends WgConfig

## How it is drawn. `over_water`: over the water that `reflects`, cut to it,
## tinted, swaying. `under_tiles`: as the reference, under every tile of the
## map, seen through the clear pixels of the tiles above it, untinted.
@export_enum("over_water", "under_tiles") var style := "over_water"
## A story condition that, holding as the player enters a map, turns every
## reflection off there (`switch_51`); empty: never.
@export var off_condition := ""
## `over_water`: multiplies the reflection, paler and bluer than the walker.
@export var tint := Color(0.6, 0.8, 1.0, 0.45)
## `over_water`: how far the reflection rises back towards the feet, in
## pixels: the bottom rows of a character's picture are usually empty, and
## the mirror doubles the gap.
@export var lift := 5.0
