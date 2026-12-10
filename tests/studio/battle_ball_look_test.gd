extends GdUnitTestSuite

# Studio's ball on its battle screen (feature 33, step 9): its item's sheet
# (`graphics/ball/`), each step of the reference's throw on its cells; the
# Pokémon's own ball as it comes out.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const StudioBall := preload("res://addons/wildgrass/studio/look/studio_battle_ball.gd")
const ScreenBall := preload("res://addons/wildgrass/battle/battle_screen_ball.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A ball item `id` whose sheet, 64 × 2048, is in `file` (none: it names
## none).
func _ball(id: StringName, file: String) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.kind = &"ball"
	if not file.is_empty():
		var path := _world.sandbox.root + "graphics/ball/" + file
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Image.create(64, 2048, false, Image.FORMAT_RGBA8).save_png(path)
		item.data["ball_sheet"] = path
	_world.items.register(item)
	return item


## The screen opened on a battle of a plainmon in a Great Ball against a
## flamon, shown.
func _screen() -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	_world.party.at(0).ball = &"great_ball"
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.start()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	screen._shown[1] = battle.active(1, 0)
	screen._picture(1).visible = true
	return screen


## The cell shown at each tick of a Poké Ball thrown at the foe, `shakes`
## shakes, caught or not, the first before any tick.
func _cells(screen: WgBattleScreen, caught: bool, shakes: int, ticks: int) -> Array:
	var event := WgBattleEvent.of(&"throw", screen.battle.active(1, 0))
	event.what = &"poke_ball"
	event.values = {"caught": caught}
	event.to = shakes
	var thrown := screen.get_node(screen.ball) as StudioBall
	var cells := []
	ScreenBall.throw(screen, event)
	for tick in ticks + 1:
		if tick > 0:
			screen.advance(0.05)
		cells.append(thrown.cell())
	return cells


func test_the_ball_thrown_is_its_item_s_sheet_each_step_on_the_reference_s_cells() -> void:
	var poke := _ball(&"poke_ball", "ball_1.png")
	var screen := _screen()
	var thrown := screen.get_node(screen.ball) as Control
	assert_object(thrown.get_script()).is_same(StudioBall)
	assert_bool(thrown.visible).is_false()
	assert_object(thrown.get_theme_stylebox(&"panel")).is_instanceof(StyleBoxEmpty)
	# Where the engine's ball was, under the box.
	assert_int(thrown.get_index()).is_less(screen._node(screen.box).get_index())
	var cells := _cells(screen, true, 3, 126)
	var cell := thrown.get_node(^"Cell") as TextureRect
	assert_object((cell.texture as AtlasTexture).atlas).is_same(
		StudioBall._sheet(poke.data["ball_sheet"])
	)
	assert_vector(thrown.size).is_equal(Vector2(64, 64))
	# Thrown, 4 cells; open, 2; closing, 9, then closed; each shake's; the
	# catch's, then still.
	(
		assert_array(
			[
				cells[0],
				cells[2],
				cells[7],
				cells[8],
				cells[10],
				cells[15],
				cells[16],
				cells[21],
				cells[25],
				cells[26],
				cells[46],
				cells[56],
				cells[58],
				cells[59],
				cells[66],
				cells[116],
				cells[120],
				cells[125],
				cells[126]
			]
		)
		. is_equal([0, 1, 3, 4, 5, 5, 6, 10, 14, 3, 3, 17, 16, 15, 17, 27, 29, 31, 17])
	)
	assert_vector((thrown as WgBattleBall).centre()).is_equal_approx(
		screen._anchor(1) - Vector2(0, 8), Vector2.ONE * 0.001
	)
	# No rocking, no dimming.
	assert_array([thrown.rotation, thrown.modulate]).is_equal([0.0, Color.WHITE])


func test_a_ball_blocked_goes_back_closed() -> void:
	_ball(&"poke_ball", "ball_1.png")
	var screen := _screen()
	var event := WgBattleEvent.of(&"throw", screen.battle.active(1, 0))
	event.what = &"poke_ball"
	event.values = {"blocked": true}
	var thrown := screen.get_node(screen.ball) as StudioBall
	ScreenBall.throw(screen, event)
	var cells := []
	for _tick in 13:
		screen.advance(0.05)
		cells.append(thrown.cell())
	# Closed on its way back.
	assert_array(cells.slice(7)).is_equal([3, 3, 3, 3, 3, 3])


func test_a_ball_broken_free_breaks_on_its_cells() -> void:
	_ball(&"poke_ball", "ball_1.png")
	var cells := _cells(_screen(), false, 1, 89)
	assert_array([cells[76], cells[79], cells[84], cells[85], cells[86], cells[89]]).is_equal(
		[20, 22, 25, 26, 26, 26]
	)


func test_a_pokemon_comes_out_of_its_own_ball_thrown_then_opening() -> void:
	_ball(&"poke_ball", "ball_1.png")
	var great := _ball(&"great_ball", "ball_2.png")
	var screen := _screen()
	var thrown := screen.get_node(screen.ball) as StudioBall
	thrown.hold(_world.items.item(&"poke_ball"))
	thrown.show_cell(20)
	screen._send_out(WgBattleEvent.of(&"send_out", screen.battle.active(0, 0)))
	var cell := thrown.get_node(^"Cell") as TextureRect
	assert_object((cell.texture as AtlasTexture).atlas).is_same(
		StudioBall._sheet(great.data["ball_sheet"])
	)
	# Thrown from the hand: its first cell; landed, it opens.
	assert_int(thrown.cell()).is_equal(0)
	screen.advance(WgBattleScreen._ScreenIntro.THROW)
	assert_int(thrown.cell()).is_equal(4)


func test_a_ball_without_its_sheet_shows_nothing() -> void:
	_ball(&"poke_ball", "")
	var screen := _screen()
	var thrown := screen.get_node(screen.ball) as StudioBall
	var cell := thrown.get_node(^"Cell") as TextureRect
	for item: WgItem in [_world.items.item(&"poke_ball"), null]:
		thrown.hold(item)
		assert_object(cell.texture).is_null()
	# No file read for it.
	assert_bool(StudioBall._sheets.has("")).is_false()
