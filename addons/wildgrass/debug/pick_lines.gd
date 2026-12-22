## The lines of a debug page that picks one of the game's species, natures,
## abilities, moves or items: each its name, running `action` with its id.
## Species and natures by number, the others by name. `pick` holds the id.
extends RefCounted


static func species(services: WgServices, action: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: StringName in services.species.ids():
		var each := services.species.find(id)
		if each != null:
			found.append(line(services, id, each.name, action))
	return found


static func natures(services: WgServices, action: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for nature in services.natures.all():
		found.append(line(services, nature.id, nature.name, action))
	return found


static func abilities(
	services: WgServices, action: Callable, except: Array[StringName] = []
) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for ability in services.abilities.all():
		if ability.id not in except:
			found.append(line(services, ability.id, ability.name, action))
	return by_name(found)


static func moves(
	services: WgServices, action: Callable, except: Array[StringName] = []
) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for move in services.moves.all():
		if move.id not in except:
			found.append(line(services, move.id, move.name, action))
	return by_name(found)


## The items `test`, `func(item: WgItem) -> bool`, is true of.
static func items(services: WgServices, action: Callable, test: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: StringName in services.items.ids():
		var item := services.items.item(id)
		if item != null and bool(test.call(item)):
			found.append(line(services, id, item.name, action))
	return by_name(found)


## A line named `name`, its id with none, running `action` with `id`.
static func line(
	services: WgServices, id: StringName, name: String, action: Callable
) -> Dictionary:
	return {
		"label": services.texts.label(name) if not name.is_empty() else String(id),
		"action": action.bind(id),
		"pick": id
	}


static func by_name(lines: Array[Dictionary]) -> Array[Dictionary]:
	lines.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return str(a["label"]).naturalnocasecmp_to(str(b["label"])) < 0
	)
	return lines
