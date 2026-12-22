## The particles as Studio's scripts show them (`<module>::Particles`,
## `particles`): one played on a character's cell, or by a name, once at a
## time. The Studio layer's; nothing of the engine depends on it.
extends RefCounted

const _StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")

## The particles shown by name (`add_named_particle`), by their name; null:
## none shown. A particle ends with its map and at the title.
static var _named: Dictionary[String, WgParticlesService.Shown] = {}

var _events: WeakRef


func _init(events: WgEventsService) -> void:
	_events = weakref(events)


## The reference's `add_particle`: the particle `id` (`:rock_climb`) on the
## cell `character` (`gp`, Studio's view of a character) stands on, where it
## plays (`Wildgrass.particles.show()`). Nothing for anything else.
func add_particle(character: Variant, id: Variant, _params: Variant = {}) -> void:
	_show(character, id)


## The reference's `add_named_particle`: as `add_particle`, unless the one
## shown by `particle_name` is still on.
func add_named_particle(
	particle_name: Variant, character: Variant, id: Variant, _params: Variant = {}
) -> void:
	var named: WgParticlesService.Shown = _named.get(str(particle_name))
	if named != null and not named.ended:
		return
	_named[str(particle_name)] = _show(character, id)


func _show(character: Variant, id: Variant) -> WgParticlesService.Shown:
	var events: WgEventsService = _events.get_ref()
	if events == null or events.particles == null or not character is _StudioCharacter:
		return null
	return events.particles.show((character as _StudioCharacter).walker, StringName(str(id)))
