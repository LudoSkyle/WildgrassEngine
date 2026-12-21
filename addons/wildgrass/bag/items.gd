## What items there are: those the game registers, then its resources
## (`res://items/<id>.tres`), then what sources give, each read the first time
## it is asked for. And what using one does.
class_name WgItemsService
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _ConfigRegistry := preload("res://addons/wildgrass/core/config/config_registry.gd")

@warning_ignore("shadowed_global_identifier") var log: _Log
## Uses an item that works on a Pokémon, called with its id, awaited; it
## returns how many were used up: the party's `use_item`.
var pokemon_user: Callable

var _paths: _Paths
var _config: _ConfigRegistry
var _items: Dictionary[StringName, WgItem] = {}
var _uses: Dictionary[StringName, Callable] = {}
var _pokemon_uses: Dictionary[StringName, Dictionary] = {}
var _unknown: Dictionary[StringName, bool] = {}
var _sources: Array[Callable] = []
var _listers: Array[Callable] = []


func _init(paths: _Paths, logger: _Log, config_registry: _ConfigRegistry) -> void:
	_paths = paths
	log = logger
	_config = config_registry


## Makes `item` known by its id; it wins over a resource or a source's.
func register(item: WgItem) -> void:
	if item.id.is_empty():
		log.error(&"items", "an item needs an id")
		return
	_items[item.id] = item


## Adds an origin of items: `source` is given an id the engine does not have
## and returns its `WgItem`, or null; `lister`, if given, returns the ids it
## has.
func add_source(source: Callable, lister := Callable()) -> void:
	_sources.append(source)
	if lister.is_valid():
		_listers.append(lister)


## Every item id known, none read: registered, the folder's, the sources'
## that list theirs.
func ids() -> Array[StringName]:
	var known: Array[StringName] = []
	known.assign(_items.keys())
	var folder := _paths.root(&"items")
	if not folder.is_empty() and DirAccess.dir_exists_absolute(folder):
		# Numbers counted: tm2, tm10, tm100, as a player reads them.
		var files: Array[String] = []
		files.assign(DirAccess.get_files_at(folder))
		var natural := func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0
		files.sort_custom(natural)
		for file in files:
			var name := file.trim_suffix(".remap")
			if name.ends_with(".tres") and StringName(name.get_basename()) not in known:
				known.append(StringName(name.get_basename()))
	for lister in _listers:
		var listed: Variant = lister.call()
		for id: Variant in listed if listed is Array else []:
			if StringName(str(id)) not in known:
				known.append(StringName(str(id)))
	return known


## Every file of the folder not read yet, `[id, path]`: what the data
## loader reads at start (foundation: Data).
func pending_loads() -> Array:
	var pending := []
	var folder := _paths.root(&"items")
	if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
		return pending
	for file in DirAccess.get_files_at(folder):
		var name := file.trim_suffix(".remap")
		if name.ends_with(".tres") and not _items.has(StringName(name.get_basename())):
			pending.append([StringName(name.get_basename()), folder.path_join(name)])
	return pending


## The ids the sources list that nothing gave yet, nor the folder has.
func source_ids() -> Array[StringName]:
	var listed: Array[StringName] = []
	for lister in _listers:
		var given: Variant = lister.call()
		for id: Variant in given if given is Array else []:
			var known := StringName(str(id))
			if (
				not _items.has(known)
				and known not in listed
				and _from_folder_path(known).is_empty()
			):
				listed.append(known)
	return listed


## Takes `resource`, read for `id` by the data loader, unless one is known
## for that id already (registered wins).
func adopt(id: StringName, resource: Resource) -> void:
	if _items.has(id) or not resource is WgItem:
		return
	if (resource as WgItem).id.is_empty():
		(resource as WgItem).id = id
	_items[id] = resource


## `find` for the data loader: `report` false keeps an unknown one quiet.
func find(id: StringName, report := true) -> WgItem:
	return item(id) if report else _find(id)


func _from_folder_path(id: StringName) -> String:
	var path := _paths.resolve(&"items", "%s.tres" % id)
	return path if not path.is_empty() and ResourceLoader.exists(path) else ""


## The item of that id; null, logged once, if unknown.
func item(id: StringName) -> WgItem:
	var found := _find(id)
	if found == null and not _unknown.has(id):
		_unknown[id] = true
		log.error(&"items", "unknown item '%s'" % id)
	return found


func has(id: StringName) -> bool:
	return _find(id) != null


func _find(id: StringName) -> WgItem:
	if _items.has(id):
		return _items[id]
	var found := _from_folder(id)
	for source in _sources:
		if found != null:
			break
		found = source.call(id) as WgItem
	if found == null:
		return null
	if found.id.is_empty():
		found.id = id
	_items[id] = found
	return found


func _from_folder(id: StringName) -> WgItem:
	var path := _paths.resolve(&"items", "%s.tres" % id)
	if not ResourceLoader.exists(path):
		return null
	var found := load(path) as WgItem
	if found == null:
		log.error(&"items", "%s: not a WgItem" % path.get_file())
	return found


## `use` is what using an item does, by its id or its kind: called with the
## item's id, maybe a coroutine; it returns false if the item was not used up.
func add_use(id_or_kind: StringName, use: Callable) -> void:
	_uses[id_or_kind] = use


## What using `found` does, by its id, else its kind; for an item that
## works on a Pokémon, `pokemon_user`; invalid if nothing.
func use_of(found: WgItem) -> Callable:
	if _uses.has(found.id):
		return _uses[found.id]
	if not found.kind.is_empty() and _uses.has(found.kind):
		return _uses[found.kind]
	if not pokemon_use_of(found).is_empty() and pokemon_user.is_valid():
		return pokemon_user
	return Callable()


## How an item works on a Pokémon, by its id or its kind: `can`, called
## with the item and a Pokémon, true if it would do something; `use`, with
## the same, maybe a coroutine, returning how many were used up (0: none).
## For an item that works on a move: `move_text`, the question; `move_can`
## and `move_use`, called with the item, the Pokémon and a `WgMoveSlot`.
## `can` may say null: it may not help that one again (a TM's move known),
## a third note on the party screen; `notes`, the party screen's three
## (able, unable, null's), else its own; `stays`, true to leave the party
## screen open once used, while the bag holds one more (feature 29).
func add_pokemon_use(id_or_kind: StringName, use: Dictionary) -> void:
	_pokemon_uses[id_or_kind] = use


## How `found` works on a Pokémon, by its id, else its kind; empty if not.
func pokemon_use_of(found: WgItem) -> Dictionary:
	if _pokemon_uses.has(found.id):
		return _pokemon_uses[found.id]
	if not found.kind.is_empty() and _pokemon_uses.has(found.kind):
		return _pokemon_uses[found.kind]
	return {}


func bag_config() -> WgBagConfig:
	return _config.get_config(&"bag") as WgBagConfig
