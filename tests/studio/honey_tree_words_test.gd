extends GdUnitTestSuite

# Studio's `honey_tree_event(id)` (feature 42), as the reference's: the
# scent, the Honey offered and slathered, the Pokémon there said, fought
# once it may be.

const World := preload("res://tests/studio/support/studio_script_world.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

const WAIT := 21540

var _world: World
var _trees: WgHoneyTrees
var _clock := [1000]
var _met: Array[String] = []


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)
	var honey := WgItem.new()
	honey.id = &"honey"
	honey.name = "Honey"
	_world.items.register(honey)
	_trees = _world.services.honey_trees
	_trees.now = func() -> int: return _clock[0]
	_clock[0] = 1000
	_met = []
	# No party to lead: the wild Pokémon is met all the same.
	_world.encounters.party = null
	_world.encounters.start = func(pokemon: Dictionary) -> void:
		_met.append("%s %d" % [pokemon["species"], pokemon["level"]])


func after_test() -> void:
	StudioWords.remove()
	_world.root.free()
	_world.cleanup()


## The tree's event, its list `honey_tree_event(id)`, started; the texts
## shown, each answered with `answers` in turn (`ui_accept` once they run
## out), until the list ends.
func _visit(id: int, answers: Array[String] = []) -> Array[String]:
	var event := _world.event_at(Vector2i(5, 5), 3)
	var script := WgEventScript.new()
	script.source = "await honey_tree_event(%d)" % id
	event.pages[0].commands.assign([script])
	_world.events.start(event)
	var said: Array[String] = []
	for _frame in 200:
		_world.events.advance(0.016)
		await get_tree().process_frame
		var box := _world.dialogue.box
		if is_instance_valid(box) and box.visible:
			box.set_process(false)
			box.advance(10.0)
			var shown := box.shown_text()
			if said.is_empty() or said[-1] != shown:
				said.append(shown)
			var answer: String = answers.pop_front() if not answers.is_empty() else "ui_accept"
			for action in answer.split(" "):
				_world.press(action)
		elif not _world.events.main.is_running():
			break
	return said


func test_with_no_pokemon_the_scent_is_said_and_without_honey_nothing_is_asked() -> void:
	var said := await _visit(0)
	assert_array(said).is_equal(["There is a sweet scent in the air..."])
	assert_int(_trees.tree(0)["column"]).is_equal(0)


func test_with_honey_no_keeps_it_yes_slathers_the_tree_with_one() -> void:
	_world.bag.add(&"honey", 2)
	var said := await _visit(0, ["ui_accept", "ui_down ui_accept"])
	assert_array(said).is_equal(
		["There is a sweet scent in the air...", "Do you want to slather this tree with honey?"]
	)
	assert_int(_world.bag.count(&"honey")).is_equal(2)
	assert_bool(_trees.tree(0).has("slathered")).is_false()
	await _visit(0)
	assert_int(_world.bag.count(&"honey")).is_equal(1)
	assert_int(_trees.tree(0)["slathered"]).is_equal(1000)


func test_a_pokemon_not_ready_is_said_and_the_honey_offered_again_ready_it_comes_out() -> void:
	_world.bag.add(&"honey", 1)
	_trees.restore({"trees": {"2": {"column": 2, "mon_index": 5, "shakes": 1, "slathered": 1000}}})
	var said := await _visit(2, ["ui_accept", "ui_down ui_accept"])
	assert_array(said).is_equal(
		["The bark is slathered with Honey...", "Do you want to slather this tree with honey?"]
	)
	assert_array(_met).is_empty()
	_clock[0] = 1000 + WAIT + 1
	said = await _visit(2)
	assert_array(said).is_equal(["The bark is slathered with Honey..."])
	assert_int(_met.size()).is_equal(1)
	assert_str(_met[0]).starts_with("heracross ")
	assert_bool(_trees.has_pokemon(2)).is_false()
	assert_int(_world.bag.count(&"honey")).is_equal(1)
