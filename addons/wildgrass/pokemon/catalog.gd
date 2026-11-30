## Resources by id: those registered, then the folder's (`<id>.tres`), then
## what sources give, each read the first time it is asked for. Species and
## types keep theirs in one.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")
const _Log := preload("res://addons/wildgrass/core/log/log.gd")

var _paths: _Paths
var _log: _Log
## The paths kind of the folder.
var _kind: StringName
var _script: GDScript
var _channel: StringName
## What one is called in the log: `species`, `type`.
var _what: String
var _found: Dictionary[StringName, Resource] = {}
var _unknown: Dictionary[StringName, bool] = {}
## Each {"read", "ids"}.
var _sources: Array[Dictionary] = []
## The ids the sources list, read once.
var _known_ids: Dictionary[StringName, bool] = {}


func _init(paths: _Paths, logger: _Log, kind: StringName, script: GDScript, channel: StringName, what: String) -> void:
	_paths = paths
	_log = logger
	_kind = kind
	_script = script
	_channel = channel
	_what = what


func register(resource: Resource, id: StringName) -> void:
	if id.is_empty():
		_log.error(_channel, "a %s needs an id" % _what)
		return
	_found[id] = resource


func add_source(read: Callable, ids: Callable) -> void:
	_sources.append({"read": read, "ids": ids})
	_known_ids = {}


## True if `id` was registered (or found already): what the folder says may
## not be it.
func is_registered(id: StringName) -> bool:
	return _found.has(id)


## True if `id` is known, none read: found already, a file of the folder,
## or listed by a source. Telling it by reading it would load every species
## a Pokédex lists (a save's card counts them).
func knows(id: StringName) -> bool:
	if _found.has(id):
		return true
	var path := _paths.resolve(_kind, "%s.tres" % id)
	if not path.is_empty() and ResourceLoader.exists(path):
		return true
	if _known_ids.is_empty():
		for source: Dictionary in _sources:
			var listed: Variant = (source["ids"] as Callable).call() if (source["ids"] as Callable).is_valid() else []
			for listed_id: Variant in listed:
				_known_ids[StringName(str(listed_id))] = true
	return _known_ids.has(id)


## The resource of that id; null if unknown, logged once when `report`.
func find(id: StringName, report := true) -> Resource:
	if _found.has(id):
		return _found[id]
	var found := _from_folder(id)
	for source: Dictionary in _sources:
		if found != null:
			break
		var given: Variant = (source["read"] as Callable).call(id)
		found = given as Resource if _is_ours(given) else null
	if found == null:
		if report and not _unknown.has(id):
			_unknown[id] = true
			_log.error(_channel, "unknown %s '%s'" % [_what, id])
		return null
	if StringName(found.get(&"id")).is_empty():
		found.set(&"id", id)
	_found[id] = found
	return found


## Every id known, none read: registered, the folder's, the sources'.
func ids() -> Array[StringName]:
	var known: Array[StringName] = []
	known.assign(_found.keys())
	var folder := _paths.root(_kind)
	if not folder.is_empty() and DirAccess.dir_exists_absolute(folder):
		var files := DirAccess.get_files_at(folder)
		files.sort()
		for file in files:
			var id := StringName(file.trim_suffix(".remap").trim_suffix(".tres")) if file.trim_suffix(".remap").ends_with(".tres") else &""
			if not id.is_empty() and id not in known:
				known.append(id)
	for source: Dictionary in _sources:
		var listed: Variant = (source["ids"] as Callable).call() if (source["ids"] as Callable).is_valid() else []
		for id: Variant in listed:
			if StringName(str(id)) not in known:
				known.append(StringName(str(id)))
	return known


## Every file of the folder not read yet, `[id, path]`: what the data
## loader reads at start (foundation: Data).
func pending_loads() -> Array:
	var pending := []
	var folder := _paths.root(_kind)
	if folder.is_empty() or not DirAccess.dir_exists_absolute(folder):
		return pending
	for file in DirAccess.get_files_at(folder):
		var name := file.trim_suffix(".remap")
		if name.ends_with(".tres") and not _found.has(StringName(name.get_basename())):
			pending.append([StringName(name.get_basename()), folder.path_join(name)])
	return pending


## The ids the sources list that nothing gave yet, nor the folder has.
func source_ids() -> Array[StringName]:
	var listed: Array[StringName] = []
	var folder := _paths.root(_kind)
	for source: Dictionary in _sources:
		var given: Variant = (source["ids"] as Callable).call() if (source["ids"] as Callable).is_valid() else []
		for id: Variant in given:
			var known := StringName(str(id))
			if not _found.has(known) and known not in listed and not (not folder.is_empty() and ResourceLoader.exists(folder.path_join("%s.tres" % known))):
				listed.append(known)
	return listed


## Takes `resource`, read for `id` by the data loader, unless one is known
## for that id already (registered wins).
func adopt(id: StringName, resource: Resource) -> void:
	if _found.has(id) or not _is_ours(resource):
		return
	if StringName(resource.get(&"id")).is_empty():
		resource.set(&"id", id)
	_found[id] = resource


## Every resource known, read.
func all() -> Array[Resource]:
	var found: Array[Resource] = []
	for id in ids():
		var resource := find(id, false)
		if resource != null:
			found.append(resource)
	return found


func _from_folder(id: StringName) -> Resource:
	var path := _paths.resolve(_kind, "%s.tres" % id)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var loaded := load(path)
	if not _is_ours(loaded):
		_log.error(_channel, "%s: not a %s" % [path.get_file(), _script.get_global_name()])
		return null
	return loaded


func _is_ours(value: Variant) -> bool:
	return value is Resource and is_instance_of(value, _script)
