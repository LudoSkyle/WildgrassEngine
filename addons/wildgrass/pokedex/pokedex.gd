# gdlint: disable=max-public-methods
# A service's face: games call its methods, so it stays one service.
## What the player has seen and caught, form by form, and the Pokédexes that
## list species in a region's order: those the game registers, then its
## resources (`res://dex/<id>.tres`), then what sources give; `national`, if
## none has that id, is every species by national number.
class_name WgPokedexService
extends RefCounted

## A form of species `id` was seen; `first`: the first time.
signal seen(id: StringName, form: int, first: bool)
signal caught(id: StringName, form: int, first: bool)

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")
const _Catalog := preload("res://addons/wildgrass/pokemon/catalog.gd")
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## The ids of the player's Pokédexes, in order: the config's at a new game.
var dexes: Array[StringName]:
	get:
		if _dexes.is_empty():
			var given: Array[StringName] = []
			for id in config().dexes:
				given.append(StringName(id))
			return given
		return _dexes.duplicate()
## The Pokédex shown: the first of `dexes` unless one was chosen.
var dex: StringName:
	get:
		return _dex if not _dex.is_empty() and _dex in dexes else dexes[0]
	set(value):
		_dex = value

var _config: _ConfigRegistry
var _species: _SpeciesData
var _catalog: _Catalog
## Species id -> its forms seen, sorted.
var _seen: Dictionary[StringName, Array] = {}
var _caught: Dictionary[StringName, Array] = {}
## Species id -> how many the player defeated in battle (feature 33).
var _defeated: Dictionary[StringName, int] = {}
## Species id -> how many the player caught (feature 13).
var _times_caught: Dictionary[StringName, int] = {}
var _dexes: Array[StringName] = []
var _dex: StringName = &""
var _national: WgDex
var _skipped: Dictionary[String, bool] = {}


func _init(
	paths: _Paths, logger: _Log, config_registry: _ConfigRegistry, species: _SpeciesData
) -> void:
	log = logger
	_config = config_registry
	_species = species
	_catalog = _Catalog.new(paths, logger, &"dex", WgDex, &"pokedex", "Pokédex")


func config() -> WgPokedexConfig:
	return _config.get_config(&"pokedex") as WgPokedexConfig


## Records form `form` of species `id` as seen; true the first time. False
## for an unknown species.
func see(id: StringName, form := 0) -> bool:
	if _species.find(id) == null:
		return false
	var first := _add(_seen, id, form)
	seen.emit(id, form, first)
	return first


## Records form `form` of species `id` as caught, so seen too; true the first
## time it is caught.
func catch(id: StringName, form := 0) -> bool:
	if _species.find(id) == null:
		return false
	var first_seen := _add(_seen, id, form)
	seen.emit(id, form, first_seen)
	var first := _add(_caught, id, form)
	caught.emit(id, form, first)
	return first


## True if form `form` of species `id` was seen; -1: any form.
func is_seen(id: StringName, form := -1) -> bool:
	return _has(_seen, id, form)


func is_caught(id: StringName, form := -1) -> bool:
	return _has(_caught, id, form)


## The forms of species `id` seen, sorted.
func forms_seen(id: StringName) -> Array[int]:
	var forms: Array[int] = []
	forms.assign(_seen.get(id, []))
	return forms


func forms_caught(id: StringName) -> Array[int]:
	var forms: Array[int] = []
	forms.assign(_caught.get(id, []))
	return forms


## Species `id` as never seen.
func forget(id: StringName) -> void:
	_seen.erase(id)
	_caught.erase(id)


## Form `form` of species `id` as never seen, nor caught (-1: every form,
## as `forget()`); a species with no form left is not seen.
func unsee(id: StringName, form := -1) -> void:
	_remove(_seen, id, form)
	_remove(_caught, id, form)


## Form `form` of species `id` as never caught (-1: every form), still
## seen.
func uncatch(id: StringName, form := -1) -> void:
	_remove(_caught, id, form)


## Makes `found` known by its id; it wins over a resource or a source's.
func register(found: WgDex) -> void:
	_catalog.register(found, found.id)


## Adds an origin of Pokédexes: `read` is given an id the engine does not
## have and returns its `WgDex`, or null; `ids` returns the ids it has.
func add_source(read: Callable, ids := Callable()) -> void:
	_catalog.add_source(read, ids)


## The Pokédex of that id; `national` is the engine's if none has that id.
## Null, logged once, if unknown.
func find(id: StringName) -> WgDex:
	var found := _catalog.find(id, id != &"national") as WgDex
	if found == null and id == &"national":
		return national()
	return found


## Every species by national number, form 0.
func national() -> WgDex:
	if _national == null:
		_national = WgDex.new()
		_national.id = &"national"
		_national.name = "wg.pokedex.national"
		# Ordered by number, none read when the species have their index.
		var every := _species.ids()
		var numbers := {}
		for id in every:
			numbers[id] = _species.number_of(id)
		every.sort_custom(
			func(a: StringName, b: StringName) -> bool:
				return numbers[a] < numbers[b] or numbers[a] == numbers[b] and String(a) < String(b)
		)
		for id in every:
			_national.creatures.append({"species": id, "form": 0})
		if not every.is_empty():
			_national.start = numbers[every[0]]
	return _national


## The species of Pokédex `id` the engine knows, each `{species, form,
## number}`, in order; one it does not know is logged once and skipped.
func entries(id: StringName = dex) -> Array[Dictionary]:
	var found := find(id)
	var listed: Array[Dictionary] = []
	if found == null:
		return listed
	for index in found.creatures.size():
		var creature: Dictionary = found.creatures[index]
		var species := StringName(str(creature.get("species", "")))
		if not _species.has(species):
			var problem := "Pokédex '%s' lists an unknown species '%s'" % [id, species]
			if not _skipped.has(problem):
				_skipped[problem] = true
				log.warn(&"pokedex", problem)
			continue
		var number := found.start + index
		if found == _national:
			number = _species.number_of(species)
		listed.append({"species": species, "form": int(creature.get("form", 0)), "number": number})
	return listed


## The number of `species` in Pokédex `id` (the national one by national
## number), as `entries()` gives it; 0 if it is not listed. Nothing copied:
## a summary shows it at each page.
func number_of(species: StringName, id: StringName = dex) -> int:
	var found := find(id)
	if found == null:
		return 0
	return _species.number_of(species) if found == _national else found.number_of(species)


## The species of Pokédex `id` seen, any form.
func seen_count(id: StringName = dex) -> int:
	return _count(id, _seen)


func caught_count(id: StringName = dex) -> int:
	return _count(id, _caught)


## The species of Pokédex `id` in `forms` (seen, caught), any form, none
## read: the national Pokédex is every species known, reading them all to
## order them would take seconds (a save's card counts them).
func _count(id: StringName, forms: Dictionary[StringName, Array]) -> int:
	if id == &"national" and _catalog.find(id, false) == null:
		return (
			forms
			. keys()
			. filter(func(species: StringName) -> bool: return _species.has(species))
			. size()
		)
	var found := find(id)
	if found == null:
		return 0
	var counted := {}
	for creature: Dictionary in found.creatures:
		var species := StringName(str(creature.get("species", "")))
		if forms.has(species) and _species.has(species):
			counted[species] = true
	return counted.size()


## Gives the player Pokédex `id`, last; false if it is unknown or theirs
## already.
func add_dex(id: StringName) -> bool:
	if id in dexes or find(id) == null:
		return false
	_dexes = dexes
	_dexes.append(id)
	return true


## Takes Pokédex `id` from the player; false if it is not theirs or their
## last one. The one shown, if it was, is then the first left.
func remove_dex(id: StringName) -> bool:
	var held := dexes
	if id not in held or held.size() == 1:
		return false
	held.erase(id)
	_dexes = held
	return true


## True if `event` presses the config's action `key` (`list`, `forms`,
## `cry`); an action Godot does not have is logged once, an empty one does
## nothing.
func is_action(event: InputEvent, key: String) -> bool:
	var action: String = config().actions.get(key, "")
	if action.is_empty():
		return false
	if not InputMap.has_action(action):
		var problem := "no input action '%s' (pokedex config, actions.%s)" % [action, key]
		if not _skipped.has(problem):
			_skipped[problem] = true
			log.warn(&"pokedex", problem)
		return false
	return event.is_action_pressed(action)


## Counts one more of species `id` defeated in battle (feature 33, the
## reference's "fought"). Nothing shows it; a condition or a game may read
## it.
func defeat(id: StringName) -> void:
	_defeated[id] = _defeated.get(id, 0) + 1


## How many of species `id` the player defeated.
func defeated(id: StringName) -> int:
	return _defeated.get(id, 0)


## Sets how many of species `id` the player defeated (0 at least); an
## unknown species changes nothing.
func set_defeated(id: StringName, count: int) -> void:
	if _species.find(id) != null:
		_defeated[id] = maxi(count, 0)


## Counts one more of species `id` caught (the reference's "captured"): the
## party counts each Pokémon it takes in, in the party or a box, and each it
## evolves, never an egg. Nothing shows it; a script or a game may read it.
func count_caught(id: StringName) -> void:
	if _species.find(id) != null:
		_times_caught[id] = _times_caught.get(id, 0) + 1


## How many of species `id` the player caught.
func times_caught(id: StringName) -> int:
	return _times_caught.get(id, 0)


## Sets how many of species `id` the player caught (0 at least); an
## unknown species changes nothing.
func set_times_caught(id: StringName, count: int) -> void:
	if _species.find(id) != null:
		_times_caught[id] = maxi(count, 0)


## Everything seen, caught and defeated, how many caught, and the player's
## Pokédexes, as JSON holds them.
func state() -> Dictionary:
	var beaten := {}
	for id: StringName in _defeated:
		beaten[str(id)] = _defeated[id]
	var taken := {}
	for id: StringName in _times_caught:
		taken[str(id)] = _times_caught[id]
	return {
		"seen": _forms_state(_seen),
		"caught": _forms_state(_caught),
		"defeated": beaten,
		"times_caught": taken,
		"dexes": dexes.map(func(id: StringName) -> String: return str(id)),
		"dex": str(dex)
	}


func restore(saved: Dictionary) -> void:
	reset()
	_seen = _forms_read(saved.get("seen", {}))
	_caught = _forms_read(saved.get("caught", {}))
	# A save from before battles has none.
	var beaten: Variant = saved.get("defeated", {})
	if beaten is Dictionary:
		for id: Variant in beaten:
			_defeated[StringName(str(id))] = int(beaten[id])
	# A save from before it has none.
	var taken: Variant = saved.get("times_caught", {})
	if taken is Dictionary:
		for id: Variant in taken:
			_times_caught[StringName(str(id))] = int(taken[id])
	for id: Variant in saved.get("dexes", []) if saved.get("dexes") is Array else []:
		_dexes.append(StringName(str(id)))
	_dex = StringName(str(saved.get("dex", "")))


## A new game: nothing seen, the config's Pokédexes.
func reset() -> void:
	_seen.clear()
	_caught.clear()
	_defeated.clear()
	_times_caught.clear()
	_dexes.clear()
	_dex = &""


## The `save_summary` hook: the species seen in the Pokédex shown.
func save_summary(summary: Dictionary, _slot: int) -> Dictionary:
	summary["pokedex"] = seen_count()
	return summary


static func _add(forms: Dictionary[StringName, Array], id: StringName, form: int) -> bool:
	var held: Array = forms.get_or_add(id, [])
	if form in held:
		return false
	held.append(form)
	held.sort()
	return true


static func _remove(forms: Dictionary[StringName, Array], id: StringName, form: int) -> void:
	var held: Array = forms.get(id, [])
	held.erase(form)
	if form < 0 or held.is_empty():
		forms.erase(id)


static func _has(forms: Dictionary[StringName, Array], id: StringName, form: int) -> bool:
	return forms.has(id) and (form < 0 or form in forms[id])


static func _forms_state(forms: Dictionary[StringName, Array]) -> Dictionary:
	var saved := {}
	for id: StringName in forms:
		saved[str(id)] = forms[id].duplicate()
	return saved


static func _forms_read(saved: Variant) -> Dictionary[StringName, Array]:
	var forms: Dictionary[StringName, Array] = {}
	if not saved is Dictionary:
		return forms
	for id: Variant in saved:
		var held := []
		for form: Variant in saved[id] if saved[id] is Array else []:
			if not int(form) in held:
				held.append(int(form))
		held.sort()
		forms[StringName(str(id))] = held
	return forms
