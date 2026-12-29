## Loads every data resource at start (foundation: Data), as a game reads
## its data once: the folders' files in a thread while the title
## shows, then what the sources give, a little each frame. A catalog is
## anything with `pending_loads()` (`[[id, path]]` of its files not read
## yet), `source_ids()` (the ids its sources list and nothing gave yet),
## `adopt(id, resource)` and `find(id, report)`. Apart from them, a file
## wanted soon is read in a thread of its own (`fetch()`): a Pokémon's
## icon before its box shows.
class_name WgDataService
extends RefCounted

## Everything is read.
signal loaded

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _FileReader := preload("res://addons/wildgrass/core/data/file_reader.gd")
## A frame's time taking what the thread read, then reading what the
## sources give, at most, in microseconds.
const SOURCE_BUDGET_USEC := 4000

@warning_ignore("shadowed_global_identifier") var log: _Log
## This loader's budget for sources: `SOURCE_BUDGET_USEC`.
var source_budget_usec := SOURCE_BUDGET_USEC

## Reads the catalogs' files; `_wanted`, those fetched, which wait for none
## of the catalogs'.
var _files := _FileReader.new()
var _wanted := _FileReader.new()
## Each `[catalog, id, path]` asked of `_files` and not taken yet, in order.
var _pending: Array[Array] = []
## What `_files` read of the first of them, not taken yet.
var _given: Array[Resource] = []
## Each `[catalog, id]` a source gives.
var _sourced: Array[Array] = []
## The `done` of each file fetched and not taken yet, in order.
var _fetching: Array[Callable] = []
var _done := true
var _stopped := false
var _count := 0


func _init(logger: _Log) -> void:
	log = logger


## Asks for every file of `catalogs`, read in a thread; `loaded` once all are
## read (at once if there is nothing).
func start(catalogs: Array) -> void:
	var paths: Array[String] = []
	for catalog: Object in catalogs:
		for entry: Array in catalog.call(&"pending_loads"):
			_pending.append([catalog, entry[0], entry[1]])
			paths.append(entry[1])
		for id: StringName in catalog.call(&"source_ids"):
			_sourced.append([catalog, id])
	_count = _pending.size() + _sourced.size()
	_done = false
	_files.ask(paths)
	advance()


## Asks for the file at `path`, read in a thread; `done` gets what is read,
## null if it cannot be, the frame it is taken (`advance()`). False, nothing
## asked, for a file Godot cannot read so (not imported, or none) or once
## stopped. Apart from the catalogs: `is_loaded()` and `loaded` do not wait
## for it.
func fetch(path: String, done: Callable) -> bool:
	if _stopped or not ResourceLoader.exists(path):
		return false
	_fetching.append(done)
	_wanted.ask([path])
	return true


## Takes what the threads have read, then what the sources give for a
## frame's budget; the engine calls it each frame.
func advance() -> void:
	if _stopped:
		return
	_take_fetched()
	if _done:
		return
	# What the thread has read is taken for a frame's budget, one at
	# least: taking a thousand at once held a frame 150 ms.
	_given.append_array(_files.take())
	var started := Time.get_ticks_usec()
	var taken := 0
	while taken < _given.size():
		if taken > 0 and Time.get_ticks_usec() - started > source_budget_usec:
			break
		var entry := _pending[taken]
		if _given[taken] != null:
			# Each catalog its own class: the items' or a catalog of data.
			var catalog: Object = entry[0]
			catalog.call(&"adopt", entry[1], _given[taken])
		else:
			log.error(&"data", "%s: cannot be read" % entry[2])
		taken += 1
	_pending = _pending.slice(taken)
	_given = _given.slice(taken)
	if _pending.is_empty():
		# One at least a frame, then as many as the budget allows.
		started = Time.get_ticks_usec()
		while not _sourced.is_empty():
			var entry: Array = _sourced.pop_front()
			var catalog: Object = entry[0]
			catalog.call(&"find", entry[1], false)
			if Time.get_ticks_usec() - started > source_budget_usec:
				break
	if _pending.is_empty() and _sourced.is_empty():
		_done = true
		log.info(&"data", "%d resources read" % _count)
		loaded.emit()


## Stops reading, as the game ends: the file being read is waited for,
## since Godot cannot end with one being read (it reports broken files,
## leaks, may crash or never quit). Nothing more is read, and `loaded` never
## comes.
func stop() -> void:
	_stopped = true
	_files.stop()
	_wanted.stop()
	_pending.clear()
	_given.clear()
	_fetching.clear()


func is_loaded() -> bool:
	return _done


## Returns once everything is read.
func wait() -> void:
	if not _done:
		await loaded


## Gives each file fetched and read to whoever asked, null for one that
## cannot be read.
func _take_fetched() -> void:
	for read in _wanted.take():
		# One of them may have stopped the reading.
		if _stopped:
			return
		var done: Callable = _fetching.pop_front()
		if done.is_valid():
			done.call(read)
