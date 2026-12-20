extends GdUnitTestSuite

# The mining game's screen in Godot's theme: the ping and the first game's
# words, the cursor and the tools, a blow's sounds and time, the game won
# or the wall fallen, the items given, as the reference.

const World := preload("res://tests/support/bag_screen_world.gd")
const Mouse := preload("res://tests/support/mouse.gd")


class Sounds:
	extends WgAudioService
	var played: Array[StringName] = []

	func play(role: StringName) -> void:
		played.append(role)

	func play_music(sound_name: StringName, _volume := 1.0, _pitch := 1.0) -> void:
		played.append(StringName("music " + str(sound_name)))

	func memorize() -> void:
		played.append(&"memorize")

	func fade_music(_seconds: float) -> void:
		played.append(&"fade")

	func restore() -> void:
		played.append(&"restore")


var _world: World
var _sounds: Sounds


func before_test() -> void:
	_world = World.new(self)
	_world.item(&"fire_stone", "Fire Stone", &"medicine", "")
	_world.item(&"star_piece", "Star Piece", &"medicine", "")
	_sounds = Sounds.new(_world.paths, _world.logger, _world.config, _world.species, _world.root)
	_world.services.audio = _sounds
	_world.services.mining.first_time = false


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wall of `layer` everywhere, the fire stone's one cell at (8, 6), the
## star piece's at (2, 2), an iron at (12, 10).
func _grid(layer := 2) -> WgMiningGrid:
	var grid := WgMiningGrid.new(_world.services.mining.config(), _generators())
	grid.layers.fill(layer)
	grid.items.append(_piece(&"fire_stone", Vector2i(8, 6)))
	grid.items.append(_piece(&"star_piece", Vector2i(2, 2)))
	grid.irons.append(_piece(&"square", Vector2i(12, 10), false))
	return grid


static func _generators() -> Array[RandomNumberGenerator]:
	var made: Array[RandomNumberGenerator] = []
	for index in 4:
		made.append(RandomNumberGenerator.new())
	return made


static func _piece(id: StringName, at: Vector2i, item := true) -> WgMiningPiece:
	var piece := WgMiningPiece.new(id, ["x"], 0, item)
	piece.x = at.x
	piece.y = at.y
	piece.placed = true
	return piece


## A flag set once `screen` closes.
static func _closing(screen: WgScreen) -> Array[bool]:
	var closed: Array[bool] = [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	return closed


func _open(grid: WgMiningGrid, music := "") -> WgMiningScreen:
	var screen := _world.screens.open(&"mining", {"grid": grid, "music": music}) as WgMiningScreen
	screen.set_process(false)
	return screen


## Reads the message shown; the box goes a frame later.
func _read() -> void:
	_world.write()
	_world.press("ui_accept")
	await get_tree().process_frame


## Opens the game and reads the ping: the blows may start.
func _playing(grid: WgMiningGrid) -> WgMiningScreen:
	var screen := _open(grid)
	screen.advance(1.0)
	await _read()
	return screen


func test_a_game_opens_to_its_music_then_the_ping_after_a_second_counting_the_items() -> void:
	var screen := _open(_grid())
	assert_int(_world.services.mining.launched).is_equal(1)
	assert_array(_sounds.played).is_equal([&"mining", &"mining_ping"])
	screen.advance(0.9)
	assert_bool(_world.dialogue.is_open()).is_false()
	screen.advance(0.1)
	_world.write()
	assert_str(_world.box_text()).is_equal("Something pinged in the wall! 2 confirmed!")
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.OPENING)
	_world.press("ui_accept")
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.PLAYING)
	await get_tree().process_frame
	var other := _open(_grid(), "cave")
	assert_array(_sounds.played.slice(-2)).is_equal([&"music cave", &"mining_ping"])
	assert_object(other).is_not_null()


func test_the_first_game_explains_the_kit_a_second_after_the_ping_once() -> void:
	var mining := _world.services.mining
	mining.first_time = true
	var screen := _open(_grid())
	screen.advance(1.0)
	await _read()
	assert_bool(_world.dialogue.is_open()).is_false()
	screen.advance(1.0)
	var said: Array[String] = []
	for each in 6:
		_world.write()
		said.append(_world.box_text())
		_world.press("ui_accept")
		await get_tree().process_frame
	(
		assert_array(said)
		. is_equal(
			[
				"Oh? There is a message hidden in the Explorer Kit.",
				'"To exhume treasures!"',
				"I placed a pickaxe and a mace in your Explorer Kit!",
				"Using those, you can touch the walls to dig up various items!",
				"Try to dig up everything before the wall collapses!",
				"You can do it! Good luck youth!",
			]
		)
	)
	assert_bool(mining.first_time).is_false()
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.PLAYING)
	mining.first_time = true
	mining.dynamite_unlocked = true
	screen = _open(_grid())
	screen.advance(1.0)
	await _read()
	screen.advance(1.0)
	await _read()
	await _read()
	_world.write()
	assert_str(_world.box_text()).is_equal(
		"I placed a pickaxe, a mace and some dynamites in your Explorer Kit!"
	)


func test_the_arrows_move_the_cursor_from_the_wall_s_middle_held_at_its_edges() -> void:
	var screen := await _playing(_grid())
	assert_that(screen.cursor).is_equal(Vector2i(8, 6))
	for each in 10:
		_world.press("ui_left")
	for each in 8:
		_world.press("ui_up")
	assert_that(screen.cursor).is_equal(Vector2i(0, 0))
	for each in 20:
		_world.press("ui_right")
		_world.press("ui_down")
	assert_that(screen.cursor).is_equal(Vector2i(15, 12))
	assert_bool(screen._repeats("left")).is_false()
	_world.press("ui_cancel")
	assert_bool(screen.is_closed()).is_false()


func test_the_view_key_takes_the_next_tool_round_the_dynamite_once_unlocked() -> void:
	var screen := await _playing(_grid())
	assert_array(screen.tools).is_equal([&"pickaxe", &"mace"])
	_sounds.played.clear()
	_world.press("ui_focus_next")
	assert_str(screen.tool).is_equal("mace")
	_world.press("ui_focus_next")
	assert_str(screen.tool).is_equal("pickaxe")
	assert_array(_sounds.played).is_equal([&"mining_tool", &"mining_tool"])
	_world.services.mining.dynamite_unlocked = true
	assert_array(_world.services.mining.tools()).is_equal([&"pickaxe", &"mace", &"dynamite"])


func test_a_blow_hits_the_cursor_s_cell_its_sounds_in_time_the_keys_waiting_for_it() -> void:
	var grid := _grid(4)
	var screen := await _playing(grid)
	_sounds.played.clear()
	_world.press("ui_accept")
	assert_int(grid.layers_at(Vector2i(8, 6))).is_equal(2)
	assert_int(_world.services.mining.hits[&"pickaxe"]).is_equal(1)
	assert_array(_sounds.played).is_equal([&"mining_pickaxe"])
	_world.press("ui_left")
	assert_that(screen.cursor).is_equal(Vector2i(8, 6))
	screen.advance(0.44)
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.HITTING)
	screen.advance(0.01)
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.PLAYING)
	# The second blow bares the fire stone: its sound, then the dug out's.
	_world.press("ui_accept")
	screen.advance(0.09)
	assert_array(_sounds.played.slice(1)).is_equal([&"mining_pickaxe"])
	screen.advance(0.01)
	assert_array(_sounds.played.slice(1)).is_equal([&"mining_pickaxe", &"mining_reveal"])
	screen.advance(0.06)
	assert_int(_sounds.played.size()).is_equal(3)
	screen.advance(0.01)
	assert_array(_sounds.played.slice(3)).is_equal([&"mining_dug"])
	(
		assert_array(grid.dug.map(func(piece: WgMiningPiece) -> StringName: return piece.id))
		. is_equal([&"fire_stone"])
	)


func test_a_bare_iron_hit_sounds_as_iron_one_under_earth_as_the_tool() -> void:
	var grid := _grid(2)
	var screen := await _playing(grid)
	screen.cursor = Vector2i(12, 10)
	_world.press("ui_focus_next")
	_sounds.played.clear()
	_world.press("ui_accept")
	assert_array(_sounds.played).is_equal([&"mining_iron"])
	screen.advance(1.0)
	grid.layers.fill(4)
	_sounds.played.clear()
	_world.press("ui_accept")
	assert_array(_sounds.played).is_equal([&"mining_mace"])


func test_every_item_dug_out_wins_each_said_and_given_then_the_screen_closes() -> void:
	var grid := _grid(2)
	grid.items.pop_back()
	var screen := await _playing(grid)
	var closed := _closing(screen)
	var mining := _world.services.mining
	var gifts: Array[String] = []
	_world.bag.given.connect(
		func(id: StringName, count: int) -> void: gifts.append("%s %d" % [id, count])
	)
	_world.press("ui_accept")
	screen.advance(0.2)
	assert_int(mining.won).is_equal(0)
	screen.advance(0.25)
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.PLAYING)
	screen.advance(0.0)
	assert_int(mining.won).is_equal(1)
	assert_bool(_sounds.played.has(&"mining_win")).is_true()
	_world.write()
	assert_str(_world.box_text()).is_equal("Everything has been dug up!")
	_world.press("ui_accept")
	await get_tree().process_frame
	_world.write()
	assert_str(_world.box_text()).is_equal("You obtain the item Fire Stone.")
	assert_int(_world.bag.count(&"fire_stone")).is_equal(1)
	# Received as any gift: its jingle, a TM's or a berry's own (SND-025).
	assert_array(gifts).is_equal(["fire_stone 1"])
	assert_bool(closed[0]).is_false()
	_world.press("ui_accept")
	await get_tree().process_frame
	assert_int(mining.items_dug).is_equal(1)
	assert_bool(closed[0]).is_true()


func test_the_wall_s_give_spent_it_falls_its_items_dug_out_given_all_the_same() -> void:
	var grid := _grid(2)
	grid.points = 59
	var screen := await _playing(grid)
	var closed := _closing(screen)
	var mining := _world.services.mining
	_world.press("ui_focus_next")
	_world.press("ui_accept")
	screen.advance(0.45)
	screen.advance(0.0)
	assert_int(mining.lost).is_equal(1)
	assert_int(mining.won).is_equal(0)
	assert_bool(_sounds.played.has(&"mining_fall")).is_true()
	assert_bool(_world.dialogue.is_open()).is_false()
	screen.advance(0.5)
	_world.write()
	assert_str(_world.box_text()).is_equal("The wall has collapsed!")
	_world.press("ui_accept")
	await get_tree().process_frame
	_world.write()
	assert_str(_world.box_text()).is_equal("You obtain the item Fire Stone.")
	_world.press("ui_accept")
	await get_tree().process_frame
	assert_int(_world.bag.count(&"fire_stone")).is_equal(1)
	assert_int(_world.bag.count(&"star_piece")).is_equal(0)
	assert_int(mining.items_dug).is_equal(1)
	assert_bool(closed[0]).is_true()


static func _part(screen: WgMiningScreen, part_name: String) -> Control:
	return screen.get_node("Pointer/" + part_name) as Control


## The pointer onto the wall's cell `cell`, a few pixels in.
static func _onto(screen: WgMiningScreen, cell: Vector2i) -> void:
	Mouse.move_onto(_part(screen, "Wall"), Vector2(cell) * 16 + Vector2(3, 5))


func test_the_pointer_moves_the_cursor_over_the_wall_between_blows_only() -> void:
	var grid := _grid(4)
	var screen := _open(grid)
	var wall := _part(screen, "Wall")
	assert_that(wall.get_rect()).is_equal(Rect2(0, 32, 256, 208))
	# Before the ping's words are read: still.
	screen.point_at(Vector2i(2, 3))
	assert_that(screen.cursor).is_equal(Vector2i(8, 6))
	screen.advance(1.0)
	await _read()
	_onto(screen, Vector2i(2, 3))
	assert_that(screen.cursor).is_equal(Vector2i(2, 3))
	_onto(screen, Vector2i(15, 12))
	assert_that(screen.cursor).is_equal(Vector2i(15, 12))
	# Dragged off the wall, it holds at its edge.
	screen._point_at_place(Vector2(-5, 900))
	assert_that(screen.cursor).is_equal(Vector2i(0, 12))
	screen._point_at_place(Vector2(900, -5))
	assert_that(screen.cursor).is_equal(Vector2i(15, 0))
	# During a blow: still.
	Mouse.press_on(wall, Vector2(8, 6) * 16 + Vector2(1, 1))
	_onto(screen, Vector2i(1, 1))
	assert_that(screen.cursor).is_equal(Vector2i(8, 6))


func test_a_click_hits_the_cell_under_it_once_a_blow_at_a_time() -> void:
	var grid := _grid(4)
	var screen := _open(grid)
	var wall := _part(screen, "Wall")
	screen.click_on(Vector2i(8, 6))
	assert_int(grid.layers_at(Vector2i(8, 6))).is_equal(4)
	screen.advance(1.0)
	await _read()
	_sounds.played.clear()
	Mouse.press_on(wall, Vector2(3, 4) * 16 + Vector2(15, 15))
	assert_that(screen.cursor).is_equal(Vector2i(3, 4))
	assert_int(grid.layers_at(Vector2i(3, 4))).is_equal(2)
	assert_array(_sounds.played).is_equal([&"mining_pickaxe"])
	assert_int(screen.stage).is_equal(WgMiningScreen.Stage.HITTING)
	# A click during the blow: none.
	Mouse.press_on(wall, Vector2(9, 9) * 16)
	assert_int(_world.services.mining.hits[&"pickaxe"]).is_equal(1)
	assert_int(grid.layers_at(Vector2i(9, 9))).is_equal(4)
	screen.advance(0.45)
	Mouse.press_on(wall, Vector2(9, 9) * 16)
	assert_int(grid.layers_at(Vector2i(9, 9))).is_equal(2)


func test_a_click_on_a_tool_s_button_takes_it_its_sound_even_if_held() -> void:
	var screen := _open(_grid())
	var mace := _part(screen, "Tool1")
	assert_that(_part(screen, "Tool0").get_rect()).is_equal(Rect2(264, 36, 80, 20))
	assert_that(mace.get_rect()).is_equal(Rect2(264, 56, 80, 20))
	screen.click_tool(1)
	assert_str(screen.tool).is_equal("pickaxe")
	screen.advance(1.0)
	await _read()
	_sounds.played.clear()
	Mouse.move_onto(mace)
	assert_array(_sounds.played).is_empty()
	Mouse.press_on(mace)
	assert_str(screen.tool).is_equal("mace")
	Mouse.press_on(mace)
	assert_str(screen.tool).is_equal("mace")
	Mouse.press_on(_part(screen, "Tool0"))
	assert_str(screen.tool).is_equal("pickaxe")
	assert_array(_sounds.played).is_equal([&"mining_tool", &"mining_tool", &"mining_tool"])
	assert_that(screen.cursor).is_equal(Vector2i(8, 6))
	# During a blow: none.
	_world.press("ui_accept")
	Mouse.press_on(mace)
	assert_str(screen.tool).is_equal("pickaxe")
