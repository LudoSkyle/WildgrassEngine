## The `shops` config (feature 34).
class_name WgShopsConfig
extends WgConfig

## A gift for buying many at once, as the reference's Premier Ball: `kind`,
## the kind of item bought that earns it; `every`, how many bought at once
## earn one; `item`, the item given. Empty: no gift.
@export var bonus: Dictionary = {"kind": "ball", "every": 10, "item": "premier_ball"}
## The part of an item's price the bag is paid for one sold, rounded down:
## half, as the reference's.
@export var sell_rate := 0.5
