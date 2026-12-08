## What species there are: those the game registers, then its resources
## (`res://pokemon/<id>.tres`), then what sources give, each read the first
## time it is asked for, no picture loaded before it shows.
class_name WgSpeciesService
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Catalog := preload("res://addons/wildgrass/pokemon/catalog.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log

var _paths: _Paths
var _catalog: _Catalog
var _warned: Dictionary[String, bool] = {}
## The species folder's index: id -> national number; {"": 0} when none.
var _index: Dictionary = {}


func _init(paths: _Paths, logger: _Log) -> void:
	_paths = paths
	log = logger
	_catalog = _Catalog.new(paths, logger, &"pokemon", WgSpecies, &"species", "species")


## Makes `species` known by its id; it wins over a resource or a source's.
func register(species: WgSpecies) -> void:
	_catalog.register(species, species.id)


## Adds an origin of species: `read` is given an id the engine does not have
## and returns its `WgSpecies`, or null; `ids` returns the ids it has.
func add_source(read: Callable, ids := Callable()) -> void:
	_catalog.add_source(read, ids)


## The national number of species `id`, none read when the species
## folder has its index (`index.json`: id -> number, the importer writes
## it); else read. 0 if unknown.
func number_of(id: StringName) -> int:
	if _index.is_empty():
		var path := _paths.resolve(&"pokemon", "index.json")
		var parsed: Variant = (
			JSON.parse_string(FileAccess.get_file_as_string(path))
			if not path.is_empty() and FileAccess.file_exists(path)
			else null
		)
		_index = parsed if parsed is Dictionary else {"": 0}
	if _index.has(str(id)) and not _catalog.is_registered(id):
		return int(_index[str(id)])
	var species := _catalog.find(id, false) as WgSpecies
	return species.number if species != null else 0


## Writes the index of the species of `folder` (id -> national number), each
## read once: an importer calls it after writing them. A file that cannot be
## read is left out of it and added to `unread`.
static func write_index(folder: String, unread: Array[String] = []) -> bool:
	var numbers := {}
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			# The file as just written, not one read before it.
			var species := (
				ResourceLoader.load(folder.path_join(file), "", ResourceLoader.CACHE_MODE_IGNORE)
				as WgSpecies
			)
			if species != null:
				numbers[file.get_basename()] = species.number
			else:
				unread.append(folder.path_join(file))
	var written := FileAccess.open(folder.path_join("index.json"), FileAccess.WRITE)
	if written == null:
		return false
	written.store_string(JSON.stringify(numbers, "\t", true) + "\n")
	return true


## The species of that id; null, logged once, if unknown.
func find(id: StringName) -> WgSpecies:
	return _prepared(_catalog.find(id) as WgSpecies)


func has(id: StringName) -> bool:
	return _catalog.knows(id)


## Form `form_number` of species `id`: its form 0 if it has no such form,
## logged once; null if the species is unknown or has no form.
func form(id: StringName, form_number := 0) -> WgSpeciesForm:
	var species := find(id)
	if species == null:
		return null
	var found := species.find_form(form_number)
	if found != null:
		return found
	if species.forms.is_empty() or species.forms[0] == null:
		_warn_once("species '%s' has no form" % id)
		return null
	_warn_once(
		"species '%s' has no form %d; form %d instead" % [id, form_number, species.forms[0].form]
	)
	return species.forms[0]


## The id of every species known, none read.
func ids() -> Array[StringName]:
	return _catalog.ids()


## The first species of national number `number`; null if none.
func of_number(number: int) -> WgSpecies:
	for species in all():
		if species.number == number:
			return species
	return null


## Every species, read, by national number then id.
func all() -> Array[WgSpecies]:
	var found: Array[WgSpecies] = []
	for species: Resource in _catalog.all():
		found.append(_prepared(species as WgSpecies))
	found.sort_custom(
		func(a: WgSpecies, b: WgSpecies) -> bool:
			return a.number < b.number if a.number != b.number else String(a.id) < String(b.id)
	)
	return found


## `species`, its forms reporting a missing picture or cry.
func _prepared(species: WgSpecies) -> WgSpecies:
	if species != null:
		for found in species.forms:
			if found != null and not found.on_missing.is_valid():
				found.on_missing = _paths.report_missing.bind("species %s" % species.id)
	return species


func _warn_once(message: String) -> void:
	if _warned.has(message):
		return
	_warned[message] = true
	log.warn(&"species", message)
