## The particles as Studio's scripts show them (`<module>::Particles`,
## `particles`): one played on a character's cell. The Studio layer's;
## nothing of the engine depends on it.
extends RefCounted

const _StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## The reference's `add_particle`: the particle `id` (`:rock_climb`) on the
## cell `character` (`gp`, Studio's view of a character) stands on, where it
## plays (`Wildgrass.particles.show()`). Nothing for anything else.
func add_particle(character: Variant, id: Variant) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null or events.particles == null or not character is _StudioCharacter:
		return
	events.particles.show((character as _StudioCharacter).walker, StringName(str(id)))
