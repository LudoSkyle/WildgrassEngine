extends GdUnitTestSuite

# The data read at start (foundation: Data): the folders' files in a thread
# of the engine's, then what the sources give, a little each frame.

const World := preload("res://tests/support/walking_world.gd")
const Loader := preload("res://addons/wildgrass/core/data/data_loader.gd")
const FileReader := preload("res://addons/wildgrass/core/data/file_reader.gd")

var _world: World
var _loader: Loader


func before_test() -> void:
	_world = World.new(self)
	_loader = Loader.new(_world.logger)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## Files `ids` of items in the sandbox's items folder.
func _item_files(ids: Array[String]) -> void:
	var folder := _world.sandbox.root + "items/"
	DirAccess.make_dir_recursive_absolute(folder)
	_world.sandbox.set_setting("wildgrass/paths/items", folder)
	for id in ids:
		var made := WgItem.new()
		made.name = "File %s" % id
		ResourceSaver.save(made, folder + id + ".tres")


## True if Godot's threads were asked for one of the files at `paths`.
func _is_asked_of_godot(paths: Array[String]) -> bool:
	return paths.any(
		func(path: String) -> bool:
			return (
				ResourceLoader.load_threaded_get_status(path)
				!= ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			)
	)


## Advances the loader a frame at a time until it has read everything, for
## 30 seconds by the clock at most: a busy machine reads slower. The frames
## it took.
func _until_loaded() -> int:
	var frames := 0
	var deadline := Time.get_ticks_msec() + 30_000
	while not _loader.is_loaded() and Time.get_ticks_msec() < deadline:
		_loader.advance()
		await get_tree().process_frame
		frames += 1
	return frames


func test_every_file_is_read_in_threads_a_registered_one_winning() -> void:
	_item_files(["potion", "antidote", "elixir"])
	var mine := WgItem.new()
	mine.id = &"elixir"
	mine.name = "Mine"
	_world.items.register(mine)
	var seen := []
	_loader.loaded.connect(func() -> void: seen.append(true))
	_loader.start([_world.items])
	# Registered while the files are read: it wins too.
	var late := WgItem.new()
	late.id = &"antidote"
	late.name = "Late"
	_world.items.register(late)
	await _until_loaded()
	assert_str(_world.items.item(&"antidote").name).is_equal("Late")
	assert_array(seen).is_equal([true])
	assert_array(_world.items.pending_loads()).is_empty()
	assert_str((_world.items.item(&"potion") as WgItem).name).is_equal("File potion")
	assert_str(_world.items.item(&"potion").id).is_equal("potion")
	assert_str(_world.items.item(&"elixir").name).is_equal("Mine")


func test_what_sources_give_is_read_after_one_at_least_a_frame() -> void:
	var asked: Array[StringName] = []
	_world.items.add_source(
		func(id: StringName) -> WgItem:
			asked.append(id)
			var made := WgItem.new()
			made.name = String(id)
			return made,
		func() -> Array: return ["berry", "nut", "seed"]
	)
	_loader.source_budget_usec = -1
	_loader.start([_world.items])
	assert_array(asked).is_equal([&"berry"])
	_loader.advance()
	assert_array(asked).is_equal([&"berry", &"nut"])
	await _until_loaded()
	assert_array(asked).is_equal([&"berry", &"nut", &"seed"])
	assert_array(_world.items.source_ids()).is_empty()
	# Time enough: every one in a frame.
	asked.clear()
	_world.items.add_source(
		func(id: StringName) -> WgItem:
			asked.append(id)
			return WgItem.new(),
		func() -> Array: return ["acorn", "pine"]
	)
	var quick := Loader.new(_world.logger)
	quick.source_budget_usec = 1000000000
	quick.start([_world.items])
	assert_array([asked, quick.is_loaded()]).is_equal([[&"acorn", &"pine"], true])


func test_a_catalog_of_the_species_kind_is_read_too_and_nothing_to_read_is_done_at_once() -> void:
	var folder := _world.sandbox.root + "moves/"
	DirAccess.make_dir_recursive_absolute(folder)
	_world.sandbox.set_setting("wildgrass/paths/moves", folder)
	var move := WgMove.new()
	move.power = 40
	ResourceSaver.save(move, folder + "tackle.tres")
	var catalog: Object = _world.moves.get(&"_catalog")
	_loader.start([catalog])
	await _until_loaded()
	assert_bool(catalog.call(&"is_registered", &"tackle")).is_true()
	assert_int(_world.moves.find(&"tackle").power).is_equal(40)
	var empty := Loader.new(_world.logger)
	empty.start([])
	assert_bool(empty.is_loaded()).is_true()
	await empty.wait()


func test_a_file_that_cannot_be_read_is_told_and_the_rest_read() -> void:
	_item_files(["potion"])
	_world.sandbox.write("items/broken.tres", "not a resource")
	_loader.start([_world.items])
	await _until_loaded()
	assert_bool(_loader.is_loaded()).is_true()
	(
		assert_array(
			_world.logged.filter(
				func(line: String) -> bool: return line.contains("broken.tres: cannot be read")
			)
		)
		. has_size(1)
	)
	assert_str(_world.items.item(&"potion").name).is_equal("File potion")


## Taken from Godot's threads as soon as they are said read, a file can
## leave a load record behind, leaked as the game ends: one time in hundreds,
## so that what is judged is that none is ever asked of them.
func test_no_file_is_asked_of_godot_s_threads() -> void:
	var ids: Array[String] = []
	for index in 40:
		ids.append("item_%d" % index)
	_item_files(ids)
	_item_files(["fetched"])
	var paths: Array[String] = []
	for id in ids + (["fetched"] as Array[String]):
		paths.append(_world.sandbox.root + "items/" + id + ".tres")
	var seen: Array = []
	_loader.start([_world.items])
	_loader.fetch(paths[-1], func(read: Resource) -> void: seen.append(read))
	var asked := _is_asked_of_godot(paths)
	var deadline := Time.get_ticks_msec() + 30_000
	while (seen.is_empty() or not _loader.is_loaded()) and Time.get_ticks_msec() < deadline:
		_loader.advance()
		asked = asked or _is_asked_of_godot(paths)
		await get_tree().process_frame
	assert_array([_loader.is_loaded(), seen.size(), asked]).is_equal([true, 1, false])


func test_files_read_are_taken_for_a_frame_s_budget_one_at_least_each_its_own() -> void:
	_item_files(["antidote", "elixir", "potion"])
	_loader.source_budget_usec = -1
	_loader.start([_world.items])
	_loader._files._thread.wait_to_finish()
	_loader._files._thread = null
	var left := []
	for frame in 3:
		left.append(_world.items.pending_loads().size())
		_loader.advance()
	assert_array(left + [_loader.is_loaded()]).is_equal([3, 2, 1, true])
	for id: String in ["antidote", "elixir", "potion"]:
		assert_str(_world.items.item(StringName(id)).name).is_equal("File %s" % id)


func test_without_threads_the_files_are_read_a_few_each_frame() -> void:
	_item_files(["antidote", "elixir", "potion"])
	_loader._files.threaded = false
	_loader._wanted.threaded = false
	var seen: Array = []
	_loader.start([_world.items])
	_loader.fetch(
		_world.sandbox.root + "items/potion.tres", func(read: Resource) -> void: seen.append(read)
	)
	assert_array([_loader._files._thread, _loader._wanted._thread]).is_equal([null, null])
	await _until_loaded()
	await _until_given(seen)
	assert_str(_world.items.item(&"potion").name).is_equal("File potion")
	assert_str((seen[0] as WgItem).name).is_equal("File potion")
	# No time to spare: one a call all the same, and no more.
	var queue := _loader._files._queue
	var folder := _world.sandbox.root + "items/"
	queue.add([folder + "antidote.tres", folder + "elixir.tres"])
	queue.read_for(-1)
	assert_int(queue.take().size()).is_equal(1)
	assert_bool(queue.has_more()).is_true()


## Files asked as the thread ends are read by the next.
func test_files_asked_once_the_thread_ended_are_read_in_the_order_asked() -> void:
	_item_files(["antidote", "elixir", "potion"])
	var folder := _world.sandbox.root + "items/"
	var reader := FileReader.new()
	reader.ask([folder + "potion.tres"])
	var deadline := Time.get_ticks_msec() + 30_000
	while reader._thread.is_alive() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	reader.ask([folder + "elixir.tres", folder + "none.tres", folder + "antidote.tres"])
	var read: Array[Resource] = []
	while read.size() < 4 and Time.get_ticks_msec() < deadline:
		read.append_array(reader.take())
		await get_tree().process_frame
	var names := read.map(func(item: WgItem) -> String: return item.name if item != null else "")
	assert_array(names).is_equal(["File potion", "File elixir", "", "File antidote"])
	reader.stop()


## The same file so many times that reading them all takes far longer than a
## busy machine holds a test.
func test_a_reader_stopped_or_freed_waits_for_the_file_being_read_and_reads_no_other() -> void:
	_item_files(["potion"])
	var paths: Array[String] = []
	paths.resize(20_000)
	paths.fill(_world.sandbox.root + "items/potion.tres")
	for stopped: bool in [true, false]:
		var reader := FileReader.new()
		reader.ask(paths)
		var thread := reader._thread
		var queue := reader._queue
		var read := queue._read
		if stopped:
			reader.stop()
		reader = null
		assert_array([thread.is_started(), queue.has_more()]).is_equal([false, false])
		assert_int(read.size()).is_less(paths.size())


func test_stopped_the_file_being_read_is_waited_for_and_nothing_more_read() -> void:
	var ids: Array[String] = []
	for index in 40:
		ids.append("item_%d" % index)
	_item_files(ids)
	var asked: Array[StringName] = []
	_world.items.add_source(
		func(id: StringName) -> WgItem:
			asked.append(id)
			return WgItem.new(),
		func() -> Array: return ["berry", "nut"]
	)
	var seen := []
	_loader.loaded.connect(func() -> void: seen.append(true))
	_loader.start([_world.items])
	var thread := _loader._files._thread
	_loader.stop()
	var at_stop := [asked.duplicate(), seen.duplicate(), _loader.is_loaded()]
	assert_bool(thread.is_started()).is_false()
	assert_bool(_loader._files._queue.has_more()).is_false()
	assert_array(_loader._files.take()).is_empty()
	for frame in 3:
		_loader.advance()
		await get_tree().process_frame
	assert_array([asked, seen, _loader.is_loaded()]).is_equal(at_stop)


## Advances the loader a frame at a time until `seen` holds something, for
## 30 seconds by the clock at most.
func _until_given(seen: Array) -> void:
	var deadline := Time.get_ticks_msec() + 30_000
	while seen.is_empty() and Time.get_ticks_msec() < deadline:
		_loader.advance()
		await get_tree().process_frame


func test_a_file_fetched_is_given_once_read_after_the_catalogs() -> void:
	_item_files(["potion"])
	var path := _world.sandbox.root + "items/potion.tres"
	_loader.start([])
	var seen: Array = []
	assert_bool(_loader.fetch(path, func(read: Resource) -> void: seen.append(read))).is_true()
	await _until_given(seen)
	assert_int(seen.size()).is_equal(1)
	assert_str((seen[0] as WgItem).name).is_equal("File potion")
	for frame in 3:
		_loader.advance()
		await get_tree().process_frame
	assert_int(seen.size()).is_equal(1)


func test_a_file_fetched_that_cannot_be_read_is_given_as_null_the_next_as_itself() -> void:
	_world.sandbox.write("items/broken.tres", "not a resource")
	_item_files(["potion"])
	var folder := _world.sandbox.root + "items/"
	_loader.start([])
	var broken: Array = []
	var potion: Array = []
	_loader.fetch(folder + "broken.tres", func(read: Resource) -> void: broken.append(read))
	_loader.fetch(folder + "potion.tres", func(read: Resource) -> void: potion.append(read))
	await _until_given(potion)
	assert_int(broken.size()).is_equal(1)
	assert_object(broken[0]).is_null()
	assert_str((potion[0] as WgItem).name).is_equal("File potion")


func test_no_file_or_a_stopped_loader_fetches_nothing_and_a_stop_gives_nobody_what_was() -> void:
	_item_files(["potion", "antidote"])
	var folder := _world.sandbox.root + "items/"
	var seen: Array = []
	var keep := func(read: Resource) -> void: seen.append(read)
	assert_bool(_loader.fetch(folder + "none.tres", keep)).is_false()
	assert_bool(_loader.fetch("", keep)).is_false()
	assert_bool(_loader.fetch(folder + "potion.tres", keep)).is_true()
	var thread := _loader._wanted._thread
	_loader.stop()
	assert_bool(thread.is_started()).is_false()
	assert_bool(_loader.fetch(folder + "antidote.tres", keep)).is_false()
	assert_object(_loader._wanted._thread).is_null()
	for frame in 3:
		_loader.advance()
		await get_tree().process_frame
	assert_array(seen).is_empty()


func test_a_file_given_that_stops_the_loader_is_the_last_given() -> void:
	_item_files(["potion", "antidote"])
	var folder := _world.sandbox.root + "items/"
	var seen: Array = []
	var stop := func(read: Resource) -> void:
		seen.append(read)
		_loader.stop()
	_loader.fetch(folder + "potion.tres", stop)
	_loader.fetch(folder + "antidote.tres", stop)
	_loader._wanted._thread.wait_to_finish()
	_loader._wanted._thread = null
	_loader.advance()
	assert_int(seen.size()).is_equal(1)
