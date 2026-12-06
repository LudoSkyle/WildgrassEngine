## Loads every data resource at start (foundation: Data), as a game reads
## its data once: the folders' files in Godot's threads while the title
## shows, then what the sources give, a little each frame. A catalog is
## anything with `pending_loads()` (`[[id, path]]` of its files not read
## yet), `source_ids()` (the ids its sources list and nothing gave yet),
## `adopt(id, resource)` and `find(id, report)`.
class_name WgDataService
extends RefCounted

## Everything is read.
signal loaded

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
## A frame's time taking what the threads read, then reading what the
## sources give, at most, in microseconds.
const SOURCE_BUDGET_USEC := 4000

@warning_ignore("shadowed_global_identifier")
var log: _Log
## This loader's budget for sources: `SOURCE_BUDGET_USEC`.
var source_budget_usec := SOURCE_BUDGET_USEC

## Each `[catalog, id, path]` asked of Godot's threads.
var _pending: Array[Array] = []
## Each `[catalog, id]` a source gives.
var _sourced: Array[Array] = []
var _done := true
var _stopped := false
var _count := 0


func _init(logger: _Log) -> void:
	log = logger


## Asks every file of `catalogs` of Godot's threads; `loaded` once all are
## read (at once if there is nothing).
func start(catalogs: Array) -> void:
	for catalog: Object in catalogs:
		for entry: Array in catalog.call(&"pending_loads"):
			if ResourceLoader.load_threaded_request(entry[1], "", true) == OK:
				_pending.append([catalog, entry[0], entry[1]])
			else:
				log.error(&"data", "%s: cannot be read" % entry[1])
		for id: StringName in catalog.call(&"source_ids"):
			_sourced.append([catalog, id])
	_count = _pending.size() + _sourced.size()
	_done = false
	advance()


## Takes what Godot's threads have read, then what the sources give for a
## frame's budget; the engine calls it each frame.
func advance() -> void:
	if _done or _stopped:
		return
	# What the threads have read is taken for a frame's budget, one at
	# least: taking a thousand at once held a frame 150 ms.
	var reading: Array[Array] = []
	var started := Time.get_ticks_usec()
	var taken := 0
	for entry in _pending:
		if taken > 0 and Time.get_ticks_usec() - started > source_budget_usec:
			reading.append(entry)
			continue
		var status := ResourceLoader.load_threaded_get_status(entry[2])
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			reading.append(entry)
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			# Each catalog its own class: the items' or a catalog of data.
			var catalog: Object = entry[0]
			catalog.call(&"adopt", entry[1], ResourceLoader.load_threaded_get(entry[2]))
			taken += 1
		else:
			taken += 1
			# Taken all the same: Godot keeps a request until it is.
			ResourceLoader.load_threaded_get(entry[2])
			log.error(&"data", "%s: cannot be read" % entry[2])
	_pending = reading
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


## Stops reading, as the game ends: every file still in Godot's threads is
## taken back and dropped, since Godot cannot end with one being read (it
## reports broken files, leaks, may crash or never quit). Nothing more is
## read, and `loaded` never comes.
func stop() -> void:
	_stopped = true
	for entry in _pending:
		ResourceLoader.load_threaded_get(entry[2])
	_pending.clear()


func is_loaded() -> bool:
	return _done


## Returns once everything is read.
func wait() -> void:
	if not _done:
		await loaded
