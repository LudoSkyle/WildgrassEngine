## A wild battle an event starts (feature 31): the wild Pokémon a tool
## brought out (a rod, Rock Smash, Headbutt: `Wildgrass.encounters.pending`)
## comes out, as a step's does; nothing if none waits. The reference's
## Battle Processing of its wild troops.
class_name WgEventWildBattle
extends WgEventCommand


func run(running: _Run) -> bool:
	running.meet_wild()
	return true
