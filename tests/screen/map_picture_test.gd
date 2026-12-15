extends GdUnitTestSuite

# The picture of the map (feature 21): what the screen's view draws once
# off screen, the window's screens left as they show, then as large as
# asked.

const World := preload("res://tests/support/walking_world.gd")
const Screen := preload("res://addons/wildgrass/screen/screen.gd")
const ScreenView := preload("res://addons/wildgrass/screen/screen_view.gd")

var _world: World
var _screen: Screen
## The engine's own view's layers, out of the picture's group while a test
## runs: only the test's view draws the picture.
var _engine_layers: Array[Node] = []


func before_test() -> void:
	_world = World.new(self)
	_screen = Screen.new(_world.logger, _world.config)
	_engine_layers = get_tree().get_nodes_in_group(ScreenView.IN_PICTURE)
	for layer in _engine_layers:
		layer.remove_from_group(ScreenView.IN_PICTURE)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()
	for layer in _engine_layers:
		if is_instance_valid(layer):
			layer.add_to_group(ScreenView.IN_PICTURE)


## A `width` × `height` picture, its left half red, its right half blue.
func _halves(width: int, height: int) -> Image:
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, width / 2, height), Color.RED)
	image.fill_rect(Rect2i(width / 2, 0, width - width / 2, height), Color.BLUE)
	return image


func test_the_picture_is_as_many_times_as_large_each_pixel_a_square_below_one_once() -> void:
	_screen.take_picture = func() -> Image: return _halves(4, 2)
	var tripled: Image = await _screen.picture_of_map(3)
	assert_that(tripled.get_size()).is_equal(Vector2i(12, 6))
	assert_that(tripled.get_pixel(5, 5)).is_equal(Color.RED)
	assert_that(tripled.get_pixel(6, 0)).is_equal(Color.BLUE)
	var once: Image = await _screen.picture_of_map(0)
	assert_that(once.get_size()).is_equal(Vector2i(4, 2))
	assert_that((await _screen.picture_of_map(-2) as Image).get_size()).is_equal(Vector2i(4, 2))


func test_with_no_view_or_nothing_read_there_is_no_picture() -> void:
	assert_object(await _screen.picture_of_map(2)).is_null()
	_screen.take_picture = func() -> Image: return null
	assert_object(await _screen.picture_of_map(2)).is_null()
	_screen.take_picture = func() -> Image: return Image.new()
	assert_object(await _screen.picture_of_map(2)).is_null()


## A view of `_screen` in the test's tree.
func _view() -> ScreenView:
	var view := ScreenView.new(_screen)
	_world.root.add_child(view)
	return view


func test_the_map_is_drawn_off_screen_by_a_viewport_of_the_window_s_world_and_view() -> void:
	var view := _view()
	var window := view.get_viewport()
	var kept := window.canvas_transform
	window.canvas_transform = Transform2D(0.0, Vector2(-16, -8))
	var seen: Array = []
	view.read_picture = func(rig: SubViewport) -> Image:
		seen.append_array(
			[
				rig.world_2d == window.world_2d,
				rig.size == Vector2i(window.get_visible_rect().size),
				rig.canvas_transform == window.canvas_transform,
				rig.canvas_item_default_texture_filter == window.canvas_item_default_texture_filter,
				rig.render_target_update_mode == SubViewport.UPDATE_ONCE,
				rig.get_parent() == view,
				rig.get_children().map(
					func(layer: CanvasLayer) -> Array: return [layer.name, layer.layer]
				),
			]
		)
		return _halves(4, 2)
	var picture: Image = await _screen.picture_of_map(2)
	window.canvas_transform = kept
	assert_array(seen).is_equal(
		[true, true, true, true, true, true, [["Tone", 10], ["Pictures", 20], ["Flash", 30]]]
	)
	assert_that(picture.get_size()).is_equal(Vector2i(8, 4))
	await get_tree().process_frame
	assert_object(view.get_node_or_null("MapPicture")).is_null()


func test_a_layer_of_the_group_drawn_by_the_window_is_in_the_picture_another_is_not() -> void:
	var view := _view()
	var lights := CanvasLayer.new()
	lights.name = "Lights"
	lights.layer = 15
	lights.add_to_group(ScreenView.IN_PICTURE)
	_world.root.add_child(lights)
	var screens := CanvasLayer.new()
	screens.name = "Screens"
	_world.root.add_child(screens)
	var other := SubViewport.new()
	var elsewhere := CanvasLayer.new()
	elsewhere.name = "Elsewhere"
	elsewhere.add_to_group(ScreenView.IN_PICTURE)
	other.add_child(elsewhere)
	_world.root.add_child(other)
	var not_a_layer := Node2D.new()
	not_a_layer.add_to_group(ScreenView.IN_PICTURE)
	_world.root.add_child(not_a_layer)
	var held: Array = []
	view.read_picture = func(rig: SubViewport) -> Image:
		held.append(rig.get_children().map(func(layer: CanvasLayer) -> String: return layer.name))
		if held.size() == 1:
			held.append(await _screen.picture_of_map(1) != null)
		return _halves(4, 2)
	await _screen.picture_of_map(1)
	(
		assert_array(held)
		. is_equal(
			[
				["Tone", "Pictures", "Flash", "Lights"],
				["Tone", "Pictures", "Flash", "Lights"],
				true,
			]
		)
	)


func test_the_screens_show_on_every_frame_while_the_picture_is_taken() -> void:
	var screens := CanvasLayer.new()
	var box := Label.new()
	box.text = "message"
	screens.add_child(box)
	_world.root.add_child(screens)
	var view := _view()
	view.read_picture = func(_rig: SubViewport) -> Image:
		for _frame in 3:
			await get_tree().process_frame
		return _halves(4, 2)
	var shown: Array[bool] = []
	var watch := func() -> void: shown.append(screens.visible and box.is_visible_in_tree())
	get_tree().process_frame.connect(watch)
	await get_tree().process_frame
	await _screen.picture_of_map(1)
	await get_tree().process_frame
	get_tree().process_frame.disconnect(watch)
	assert_int(shown.size()).is_greater_equal(5)
	assert_array(shown).not_contains([false])


func test_out_of_the_tree_or_headless_there_is_no_picture() -> void:
	var view := ScreenView.new(_screen)
	view.read_picture = func(_rig: SubViewport) -> Image: return _halves(4, 2)
	assert_object(await _screen.picture_of_map(1)).is_null()
	view.free()
	_view()
	assert_object(await _screen.picture_of_map(1)).is_null()
