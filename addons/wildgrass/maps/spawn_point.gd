## A named arrival point.
class_name WgSpawnPoint
extends Marker2D

## Where the traveller faces on arrival.
@export var direction := Vector2i.DOWN
## The level the traveller stands on: 0 the ground, 1 a bridge's deck.
@export var level := 0
