## Reads files in a thread of the engine's own, one after the other, and
## gives them back in the order asked. They are read with `load()`, not
## asked of Godot's threads: taken from those as soon as they are said read,
## Godot can leave a load record behind, leaked as the game ends. One thread
## reads a game's data as fast as Godot's do.
extends RefCounted

## Without threads, the time spent reading in a `take()`, in microseconds.
const BUDGET_USEC := 4000

## False where threads cannot run (a web export without them): `take()`
## reads.
var threaded := OS.has_feature("threads")

var _queue := _Queue.new()
var _thread: Thread


## Freed without `stop()`: Godot cannot free a thread still running.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _thread != null:
		_queue.drop()
		_thread.wait_to_finish()


## Asks for the files at `paths`, after those already asked.
func ask(paths: Array[String]) -> void:
	_queue.add(paths)
	_start()


## What was read since the last call, in the order asked, null for a file
## that cannot be read.
func take() -> Array[Resource]:
	if not threaded:
		_queue.read_for(BUDGET_USEC)
	if _thread != null and not _thread.is_alive():
		_thread.wait_to_finish()
		_thread = null
		# Files asked as it ended.
		_start()
	return _queue.take()


## Reads no more, as the game ends: the file being read is waited for, and
## what was read is dropped.
func stop() -> void:
	_queue.drop()
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	_queue.take()


## Starts the thread if a file is left to read and none runs.
func _start() -> void:
	if threaded and _thread == null and _queue.has_more():
		_thread = Thread.new()
		_thread.start(_queue.read_all)


## What the thread and the game's share. Apart from the reader: a thread
## holds the object whose method it runs, which would then be freed there,
## by the very thread it has to wait for.
class _Queue:
	extends RefCounted

	var _mutex := Mutex.new()
	var _to_read: Array[String] = []
	var _read: Array[Resource] = []

	func add(paths: Array[String]) -> void:
		_mutex.lock()
		_to_read.append_array(paths)
		_mutex.unlock()

	func has_more() -> bool:
		_mutex.lock()
		var more := not _to_read.is_empty()
		_mutex.unlock()
		return more

	## Forgets the files not read yet.
	func drop() -> void:
		_mutex.lock()
		_to_read.clear()
		_mutex.unlock()

	func take() -> Array[Resource]:
		_mutex.lock()
		var read := _read
		_read = []
		_mutex.unlock()
		return read

	func read_all() -> void:
		while _read_next():
			pass

	## Reads for `usec` microseconds, one file at least.
	func read_for(usec: int) -> void:
		var started := Time.get_ticks_usec()
		while _read_next() and Time.get_ticks_usec() - started < usec:
			pass

	## Reads the next file; false if there is none.
	func _read_next() -> bool:
		_mutex.lock()
		if _to_read.is_empty():
			_mutex.unlock()
			return false
		var path: String = _to_read.pop_front()
		_mutex.unlock()
		var read := load(path)
		_mutex.lock()
		_read.append(read)
		_mutex.unlock()
		return true
