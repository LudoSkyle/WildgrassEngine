## RPG Maker's Change Encounter: wild Pokémon come out of the steps again
## (`allowed`) or no more (`Wildgrass.encounters.disabled`, saved).
class_name WgEventEncounters
extends WgEventCommand

@export var allowed := true


func run(running: _Run) -> bool:
	var encounters: WgEncountersService = running.events.encounters
	if encounters == null:
		running.events.report_unsupported("encounters (no encounters service)")
		return true
	encounters.disabled = not allowed
	return true
