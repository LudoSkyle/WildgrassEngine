extends GdUnitTestSuite

# The icons read ahead (feature 37, step 2c): the party's and those of the
# boxes about to show are asked of Godot's threads, so that the PC's screen
# opens and changes box in a frame.

const World := preload("res://tests/support/battle_world.gd")
const Loader := preload("res://addons/wildgrass/core/data/data_loader.gd")

const SPECIES: Array[StringName] = [&"aquamon", &"leafmon", &"flamon", &"plainmon"]

var _world: World
## Each `[path, done]` the fetcher was asked for.
var _asked: Array = []


func before_test() -> void:
	_world = World.new(self)
	_world.boxes.config().count = 4
	_world.boxes.config().size = 2
	for species_id in SPECIES:
		_world.species.form(species_id).pictures[&"icon"] = "%s.png" % species_id
	_asked.clear()


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A fetcher that keeps what it is asked for and takes it.
func _fetcher() -> Callable:
	var asked := _asked
	return func(path: String, done: Callable) -> bool:
		asked.append([path, done])
		return true


func _asked_paths() -> Array:
	return _asked.map(func(entry: Array) -> String: return entry[0])


## Boxes 1 to 4 each full of one species, saved and restored with `fetch`.
func _restored(current: int) -> void:
	for box in 4:
		for slot in 2:
			_world.boxes.put(box, slot, _world.make(SPECIES[box]))
	_world.boxes.current = current
	var saved := _world.boxes.state()
	_world.boxes.reset()
	_world.boxes.fetch = _fetcher()
	_world.boxes.restore(saved)


## The places made so far, `[box, slot]`.
func _made() -> Array:
	var made := []
	for box in 4:
		for slot in 2:
			if _world.boxes._boxes[box]["slots"][slot] is WgPokemon:
				made.append([box, slot])
	return made


func test_the_current_box_and_those_beside_it_are_made_after_a_frame_s_budget_at_a_time() -> void:
	_restored(0)
	# Restored: nothing made nor asked for yet.
	assert_array(_made()).is_empty()
	assert_array(_asked).is_empty()
	_world.boxes.prepare_budget_usec = -1
	var steps := []
	for frame in 7:
		_world.boxes.advance()
		steps.append(_made().size())
	assert_array(steps).is_equal([1, 2, 3, 4, 5, 6, 6])
	# The current box, the next, then the one before, wrapping; never box 3.
	assert_array(_made()).is_equal([[0, 0], [0, 1], [1, 0], [1, 1], [3, 0], [3, 1]])
	# One icon asked per form.
	assert_array(_asked_paths()).is_equal(["aquamon.png", "leafmon.png", "plainmon.png"])


func test_a_box_changed_lists_its_places_in_place_of_the_others_an_empty_one_skipped() -> void:
	_restored(0)
	_world.boxes.prepare_budget_usec = 1_000_000
	_world.boxes.current = 2
	_world.boxes._boxes[3]["slots"][0] = null
	_world.boxes.advance()
	assert_array(_made()).is_equal([[1, 0], [1, 1], [2, 0], [2, 1], [3, 1]])
	assert_array(_asked_paths()).is_equal(["flamon.png", "plainmon.png", "leafmon.png"])


func test_one_box_or_two_are_listed_once_each() -> void:
	_world.boxes.config().count = 1
	_world.boxes.put(0, 0, _world.make(&"aquamon"))
	_world.boxes.fetch = _fetcher()
	_world.boxes.current = 0
	assert_array(_world.boxes._preparing).is_equal([Vector3i(0, 0, 0)])
	_world.boxes.config().count = 2
	_world.boxes.put(1, 1, _world.make(&"leafmon"))
	_world.boxes.current = 1
	assert_array(_world.boxes._preparing).is_equal([Vector3i(0, 1, 1), Vector3i(0, 0, 0)])
	# Boxes never used: none listed.
	_world.boxes.config().count = 4
	_world.boxes.current = 1
	assert_array(_world.boxes._preparing).is_equal([Vector3i(0, 1, 1), Vector3i(0, 0, 0)])


func test_without_a_fetcher_nothing_is_made_ahead() -> void:
	for box in 4:
		_world.boxes.put(box, 0, _world.make(SPECIES[box]))
	var saved := _world.boxes.state()
	_world.boxes.restore(saved)
	_world.boxes.current = 1
	_world.boxes.advance()
	assert_array(_made()).is_empty()


func test_a_pokemon_stored_added_to_the_party_or_restored_with_it_has_its_icon_asked_for() -> void:
	_world.party.add(_world.make(&"leafmon"))
	_world.party.add(_world.make(&"flamon"))
	_world.boxes.fetch = _fetcher()
	_world.party.fetch = _fetcher()
	_world.boxes.put(0, 0, _world.make(&"aquamon"))
	_world.party.add(_world.make(&"plainmon"))
	_world.party.restore(_world.party.state())
	# Each asked once: plainmon's is asked already.
	assert_array(_asked_paths()).is_equal(
		["aquamon.png", "plainmon.png", "leafmon.png", "flamon.png"]
	)


func test_a_form_s_picture_is_asked_once_as_picture_would_show_it_and_kept_once_given() -> void:
	var form := WgSpeciesForm.new()
	form.pictures = {&"icon": "plain.png", &"icon_shiny": "shiny.png"}
	var fetcher := _fetcher()
	# Shiny and female: no shiny female picture, the shiny one.
	form.fetch_picture(&"icon", true, true, fetcher)
	form.fetch_picture(&"icon", true, true, fetcher)
	assert_array(_asked_paths()).is_equal(["shiny.png"])
	var given := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	(_asked[0][1] as Callable).call(given)
	assert_object(form.picture(&"icon", true)).is_same(given)
	form.fetch_picture(&"icon", true, false, fetcher)
	# Its path changed meanwhile: the new one stays, asked for next time.
	form.fetch_picture(&"icon", false, false, fetcher)
	form.pictures[&"icon"] = "other.png"
	(_asked[1][1] as Callable).call(given)
	assert_str(str(form.pictures[&"icon"])).is_equal("other.png")
	form.fetch_picture(&"icon", false, false, fetcher)
	# None of that kind, or no fetcher: nothing asked.
	form.fetch_picture(&"front", false, false, fetcher)
	form.fetch_picture(&"icon", false, false, Callable())
	assert_array(_asked_paths()).is_equal(["shiny.png", "plain.png", "other.png"])


func test_a_picture_the_fetcher_refuses_is_asked_again_next_time() -> void:
	var form := WgSpeciesForm.new()
	form.pictures = {&"icon": "plain.png"}
	var tries: Array[String] = []
	var refusing := func(path: String, _done: Callable) -> bool:
		tries.append(path)
		return false
	form.fetch_picture(&"icon", false, false, refusing)
	form.fetch_picture(&"icon", false, false, refusing)
	assert_array(tries).is_equal(["plain.png", "plain.png"])


func test_a_picture_the_threads_could_not_read_is_reported_and_never_asked_again() -> void:
	var form := WgSpeciesForm.new()
	form.pictures = {&"icon": "plain.png", &"icon_shiny": "broken.png"}
	var told: Array[String] = []
	form.on_missing = func(path: String) -> void: told.append(path)
	var fetcher := _fetcher()
	assert_bool(form.is_fetching(&"icon", true)).is_false()
	form.fetch_picture(&"icon", true, false, fetcher)
	# Asked: the shiny one, not the plain one, is being read.
	assert_bool(form.is_fetching(&"icon", true)).is_true()
	assert_bool(form.is_fetching(&"icon")).is_false()
	assert_bool(form.is_fetching(&"front")).is_false()
	(_asked[0][1] as Callable).call(null)
	assert_bool(form.is_fetching(&"icon", true)).is_false()
	assert_array(told).is_equal(["broken.png"])
	assert_bool(form.pictures.has(&"icon_shiny")).is_false()
	form.fetch_picture(&"icon", true, false, fetcher)
	assert_array(_asked_paths()).is_equal(["broken.png", "plain.png"])


func test_an_egg_asks_for_its_form_s_egg_picture_only_one_unbound_for_none() -> void:
	var form := _world.species.form(&"aquamon")
	form.pictures[&"egg_icon"] = "egg.png"
	var egg := _world.make(&"aquamon")
	egg.steps_left = 100
	egg.fetch_picture(&"icon", _fetcher())
	form.pictures.erase(&"egg_icon")
	var other := _world.make(&"leafmon")
	other.steps_left = 100
	other.fetch_picture(&"icon", _fetcher())
	WgPokemon.new().fetch_picture(&"icon", _fetcher())
	# Hatched, shiny and female: its own.
	form.pictures[&"icon_shiny_female"] = "shiny_female.png"
	egg.steps_left = 0
	egg.code = 3
	egg.gender = WgPokemon.Gender.FEMALE
	egg.fetch_picture(&"icon", _fetcher())
	assert_array(_asked_paths()).is_equal(["egg.png", "shiny_female.png"])


func test_an_icon_asked_of_godot_s_threads_is_the_one_shown_once_read() -> void:
	var path := _world.sandbox.root + "aquamon_icon.tres"
	var image := Image.create(6, 6, false, Image.FORMAT_RGBA8)
	ResourceSaver.save(ImageTexture.create_from_image(image), path)
	var form := _world.species.form(&"aquamon")
	form.pictures[&"icon"] = path
	var loader := Loader.new(_world.logger)
	loader.start([])
	_world.party.fetch = loader.fetch
	var added := _world.make(&"aquamon")
	_world.party.add(added)
	var deadline := Time.get_ticks_msec() + 30_000
	while not form.pictures[&"icon"] is Texture2D and Time.get_ticks_msec() < deadline:
		loader.advance()
		await get_tree().process_frame
	assert_object(form.pictures[&"icon"]).is_instanceof(Texture2D)
	assert_object(added.picture(&"icon")).is_same(form.pictures[&"icon"])
	assert_int(added.picture(&"icon").get_width()).is_equal(6)
	assert_int(ResourceLoader.load_threaded_get_status(path)).is_equal(
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	)


func test_the_battle_box_shown_and_those_beside_it_are_made_after_the_boxes() -> void:
	_world.boxes.config().battle_boxes = 4
	_world.boxes.config().battle_size = 2
	_world.boxes.put(0, 0, _world.make(&"plainmon"))
	for battle in 4:
		_world.boxes.battle_put(battle, 1, _world.make(SPECIES[battle]))
	var saved := _world.boxes.state()
	_world.boxes.reset()
	_world.boxes.fetch = _fetcher()
	_world.boxes.prepare_budget_usec = 1_000_000
	_world.boxes.restore(saved)
	assert_array(_world.boxes._preparing).is_equal(
		[Vector3i(0, 0, 0), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(1, 3, 1)]
	)
	_world.boxes.advance()
	var made := []
	for battle in 4:
		made.append(_world.boxes._battles[battle][1] is WgPokemon)
	assert_array(made).is_equal([true, true, false, true])
	# Plainmon's icon asked once, for the box's.
	assert_array(_asked_paths()).is_equal(["plainmon.png", "aquamon.png", "leafmon.png"])
	# Another shown: listed in place of the others.
	_world.boxes.current_battle = 2
	assert_array(_world.boxes._preparing).is_equal(
		[Vector3i(0, 0, 0), Vector3i(1, 2, 1), Vector3i(1, 3, 1), Vector3i(1, 1, 1)]
	)
