## The `nuzlocke` config (feature 33): the story flags the Nuzlocke mode
## reads, and its clause on species already caught.
class_name WgNuzlockeConfig
extends WgConfig

## The story flag turning the mode on; empty: never on.
@export var on_flag := ""
## The story flag letting a battle that may be lost be lost all the same;
## off, the mode makes every defeat a blackout.
@export var defeat_allowed_flag := ""
## A wild species already caught, met again and not caught, does not lock
## its zone (the duplicates clause).
@export var duplicates_free := false
