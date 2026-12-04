## A wild battle an event starts (feature 31): the wild Pokémon a tool
## brought out (a rod, Rock Smash, Headbutt: `Wildgrass.encounters.pending`)
## comes out, as a step's does; nothing if none waits. The reference's
## Battle Processing of its wild troops: `can_flee` and `can_lose` go to the
## battle (feature 33).
class_name WgEventWildBattle
extends WgEventCommand

## The player may run away.
@export var can_flee := true
## Losing does not send the player back: the list goes on.
@export var can_lose := false


func run(running: _Run) -> bool:
	running.meet_wild({"can_flee": can_flee, "can_lose": can_lose})
	return true
