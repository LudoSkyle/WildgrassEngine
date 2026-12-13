extends GdUnitTestSuite

# The data read at start (foundation: Data): the folders' files in Godot's
# threads, then what the sources give, a little each frame.

const World := preload("res://tests/support/walking_world.gd")
const Loader := preload("res://addons/wildgrass/core/data/data_loader.gd")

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


func test_stopped_every_file_still_read_is_taken_back_and_nothing_more_read() -> void:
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
	_loader.stop()
	var at_stop := [asked.duplicate(), seen.duplicate(), _loader.is_loaded()]
	var folder := _world.sandbox.root + "items/"
	var still := ids.filter(
		func(id: String) -> bool:
			return (
				ResourceLoader.load_threaded_get_status(folder + id + ".tres")
				!= ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			)
	)
	assert_array(still).is_empty()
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


func test_a_file_fetched_is_given_once_read_after_the_catalogs_and_taken_back() -> void:
	_item_files(["potion"])
	var path := _world.sandbox.root + "items/potion.tres"
	_loader.start([])
	var seen: Array = []
	assert_bool(_loader.fetch(path, func(read: Resource) -> void: seen.append(read))).is_true()
	await _until_given(seen)
	assert_int(seen.size()).is_equal(1)
	assert_str((seen[0] as WgItem).name).is_equal("File potion")
	assert_int(ResourceLoader.load_threaded_get_status(path)).is_equal(
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	)
	for frame in 3:
		_loader.advance()
		await get_tree().process_frame
	assert_int(seen.size()).is_equal(1)


func test_a_file_fetched_that_cannot_be_read_is_taken_back_and_given_as_null() -> void:
	_world.sandbox.write("items/broken.tres", "not a resource")
	var path := _world.sandbox.root + "items/broken.tres"
	_loader.start([])
	var seen: Array = []
	assert_bool(_loader.fetch(path, func(read: Resource) -> void: seen.append(read))).is_true()
	var deadline := Time.get_ticks_msec() + 30_000
	while (
		ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		and Time.get_ticks_msec() < deadline
	):
		_loader.advance()
		await get_tree().process_frame
	_loader.advance()
	assert_int(seen.size()).is_equal(1)
	assert_object(seen[0]).is_null()
	assert_int(ResourceLoader.load_threaded_get_status(path)).is_equal(
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	)


func test_no_file_or_a_stopped_loader_fetches_nothing_and_a_stop_takes_back_what_was() -> void:
	_item_files(["potion", "antidote"])
	var folder := _world.sandbox.root + "items/"
	var seen: Array = []
	var keep := func(read: Resource) -> void: seen.append(read)
	assert_bool(_loader.fetch(folder + "none.tres", keep)).is_false()
	assert_bool(_loader.fetch("", keep)).is_false()
	assert_bool(_loader.fetch(folder + "potion.tres", keep)).is_true()
	_loader.stop()
	assert_int(ResourceLoader.load_threaded_get_status(folder + "potion.tres")).is_equal(
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	)
	assert_bool(_loader.fetch(folder + "antidote.tres", keep)).is_false()
	assert_int(ResourceLoader.load_threaded_get_status(folder + "antidote.tres")).is_equal(
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	)
	for frame in 3:
		_loader.advance()
		await get_tree().process_frame
	assert_array(seen).is_empty()
