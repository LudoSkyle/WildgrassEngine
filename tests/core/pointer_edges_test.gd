extends GdUnitTestSuite

# The pointer resting at a list's top or bottom edge steps it, slowly, as
# the screen's up and down keys (`pointer.gd` `scroll_at_edges()`).

const Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")
const Edges := preload("res://addons/wildgrass/core/screens/pointer_edges.gd")
const _Engine := preload("res://addons/wildgrass/wildgrass.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")
const RecordingScreen := preload("res://tests/support/recording_screen.gd")
const Mouse := preload("res://tests/support/mouse.gd")

var _sandbox: Sandbox
var _engine: _Engine
var _screen: RecordingScreen
var _rows: Array[Control] = []
var _edges: Edges
## The ways a step may go.
var _open_ways: Array[int] = [-1, 1]


func before_test() -> void:
	_sandbox = Sandbox.new()
	_engine = get_tree().root.get_node("Wildgrass") as _Engine
	_engine.screens.register(&"test_edges", _sandbox.scene("e.tscn", RecordingScreen))
	_engine.screens.register(&"test_edges_top", _sandbox.scene("t.tscn", RecordingScreen))
	_screen = _engine.screens.open(&"test_edges") as RecordingScreen
	_rows.clear()
	# Two rows of 20 under each other at (10, 50): the list is 40 high, its
	# edges 3.2.
	for at in 2:
		var row := Control.new()
		row.position = Vector2(10, 50 + 20 * at)
		row.size = Vector2(100, 20)
		_screen.add_child(row)
		_rows.append(row)
	_open_ways = [-1, 1]
	_edges = Pointer.scroll_at_edges(_screen, _rows, _can_step) as Edges


func after_test() -> void:
	for screen: WgScreen in _engine.screens.stack().duplicate():
		if screen is RecordingScreen:
			screen.close()
	_sandbox.cleanup()


func _can_step(direction: int) -> bool:
	return direction in _open_ways


## The actions the screen got, by their `dialogue` names; keys of the
## keyboard left out.
func _keys(screen: RecordingScreen = _screen) -> Array[String]:
	var actions := _engine.dialogue.config().actions
	var keys: Array[String] = []
	for event: InputEvent in screen.inputs:
		if not event is InputEventAction:
			continue
		var action := (event as InputEventAction).action
		keys.append(
			"down" if action == actions["down"] else "up" if action == actions["up"] else action
		)
	return keys


func test_the_pointer_resting_in_an_edge_steps_slowly_and_never_twice_at_once() -> void:
	assert_bool(_screen.get_children().has(_edges)).is_false()
	Mouse.move_onto(_rows[0], Vector2(50, 10))
	assert_int(_edges.direction()).is_equal(0)
	_edges.advance(2.0)
	assert_array(_keys()).is_empty()
	Mouse.move_onto(_rows[0], Vector2(50, 1))
	assert_int(_edges.direction()).is_equal(-1)
	_edges.advance(Edges.STEP_SECONDS - 0.01)
	assert_array(_keys()).is_empty()
	_edges.advance(0.02)
	assert_array(_keys()).is_equal(["up"])
	# A long frame: one step, not three, and none owed after it.
	_edges.advance(Edges.STEP_SECONDS * 3)
	_edges.advance(0.01)
	assert_array(_keys()).is_equal(["up", "up"])
	Mouse.move_onto(_rows[1], Vector2(50, 19))
	assert_int(_edges.direction()).is_equal(1)
	_edges.advance(Edges.STEP_SECONDS)
	assert_array(_keys()).is_equal(["up", "up", "down"])


func test_the_edges_are_a_share_of_the_list_s_height_inside_it() -> void:
	var found: Array[int] = []
	for point: Vector2 in [
		Vector2(60, 49),
		Vector2(60, 50),
		Vector2(60, 53.1),
		Vector2(60, 53.3),
		Vector2(60, 86.7),
		Vector2(60, 86.9),
		Vector2(60, 89.9),
		Vector2(60, 90),
		Vector2(9, 51),
		Vector2(111, 89),
	]:
		found.append(_edges.edge_at(point))
	assert_array(found).is_equal([0, -1, -1, 0, 0, 1, 1, 0, 0, 0])


func test_a_key_leaving_the_edge_or_the_list_hidden_stop_it() -> void:
	Mouse.move_onto(_rows[1], Vector2(50, 19))
	var key := InputEventKey.new()
	key.keycode = KEY_A
	key.pressed = true
	_screen.get_viewport().push_input(key, true)
	_edges.advance(5.0)
	assert_array(_keys()).is_empty()
	Mouse.move_onto(_rows[1], Vector2(50, 19))
	Mouse.move_onto(_rows[1], Vector2(50, 10))
	_edges.advance(5.0)
	assert_array(_keys()).is_empty()
	Mouse.move_onto(_rows[1], Vector2(50, 19))
	# A row hidden past an end: still the list.
	_rows[0].hide()
	_edges.advance(Edges.STEP_SECONDS)
	_rows[0].show()
	assert_array(_keys()).is_equal(["down"])
	_screen.inputs.clear()
	_rows[0].hide()
	_rows[1].hide()
	_edges.advance(5.0)
	_rows[0].show()
	_rows[1].show()
	_edges.advance(5.0)
	assert_array([_keys(), _edges.direction()]).is_equal([[], 0])
	Mouse.move_onto(_rows[1], Vector2(50, 19))
	_edges.notification(NOTIFICATION_WM_MOUSE_EXIT)
	_edges.advance(5.0)
	assert_array(_keys()).is_empty()


func test_no_step_past_the_list_s_end_nor_under_another_screen() -> void:
	_open_ways = [-1]
	Mouse.move_onto(_rows[1], Vector2(50, 19))
	_edges.advance(Edges.STEP_SECONDS)
	assert_array(_keys()).is_empty()
	_open_ways = [-1, 1]
	var top := _engine.screens.open(&"test_edges_top") as RecordingScreen
	_edges.advance(Edges.STEP_SECONDS)
	assert_array([_keys(), _keys(top)]).is_equal([[], []])
	top.close()
	await await_idle_frame()
	_edges.advance(Edges.STEP_SECONDS)
	assert_array(_keys()).is_equal(["down"])
