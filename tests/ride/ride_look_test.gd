extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const DOWN := Vector2i.DOWN
const RIGHT := Vector2i.RIGHT
const SHORE := Vector2i(4, 5)
const WATER := Vector2i(5, 5)

var _world: World
var _ride: WgRideService
var _added_run := false


func before_test() -> void:
	_world = World.new(self)
	_ride = _world.services.ride
	_added_run = not InputMap.has_action("run")
	if _added_run:
		InputMap.add_action("run")


func after_test() -> void:
	if InputMap.has_action("run"):
		Input.action_release("run")
	if _added_run:
		InputMap.erase_action("run")
	_world.root.free()
	_world.cleanup()


## Land on columns 0 to 4, the lake from column 5, a ledge in it at (6, 6).
func _lake() -> void:
	var cells := {}
	for x in range(5, 10):
		for y in 10:
			cells[Vector2i(x, y)] = T.LAKE
	cells[Vector2i(6, 6)] = T.OPEN_LEDGE
	_world.map(cells)


## The traveller on `cell`, drawn from a sheet, with a shadow.
func _player(cell := SHORE, facing := RIGHT) -> WgWalker:
	var walker := _world.walker(cell)
	var sprite := WgCharacterSprite.new()
	sprite.name = "Sprite"
	sprite.sheet = _sheet()
	walker.add_child(sprite)
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	walker.add_child(shadow)
	walker.facing = facing
	_world.maps.traveller = walker
	_world.maps.traveller_arrived.emit(facing, null)
	return walker


static func _sheet() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func test_riding_the_player_goes_at_its_ride_s_pace_and_never_runs() -> void:
	_lake()
	var player := _player(WATER)
	var other := _world.walker(Vector2i(2, 2))
	var hooks := _world.hooks
	assert_float(hooks.filter(&"step_pace", 4.0, [player, RIGHT, false])).is_equal(4.0)
	assert_bool(hooks.filter(&"can_run", true, [player])).is_true()
	_ride.surf()
	assert_float(hooks.filter(&"step_pace", 4.0, [player, RIGHT, true])).is_equal(7.5)
	assert_float(hooks.filter(&"step_pace", 4.0, [other, RIGHT, false])).is_equal(4.0)
	assert_bool(hooks.filter(&"can_run", true, [player])).is_false()
	assert_bool(hooks.filter(&"can_run", true, [other])).is_true()
	_ride.reset()
	_ride.ride(&"bike")
	assert_float(hooks.filter(&"step_pace", 4.0, [player, RIGHT, false])).is_equal(15.0)
	# A ride the config leaves out walks.
	_ride.config().paces.erase("bike")
	assert_float(hooks.filter(&"step_pace", 3.0, [player, RIGHT, false])).is_equal(3.0)


func test_riding_the_player_holds_its_ride_s_time_before_a_step() -> void:
	_lake()
	var player := _player(WATER)
	var other := _world.walker(Vector2i(2, 2))
	var hooks := _world.hooks
	assert_float(hooks.filter(&"hold_seconds", 0.12, [player])).is_equal(0.12)
	_ride.surf()
	assert_float(hooks.filter(&"hold_seconds", 0.12, [player])).is_equal(0.1)
	assert_float(hooks.filter(&"hold_seconds", 0.12, [other])).is_equal(0.12)
	_ride.reset()
	_ride.ride(&"bike")
	assert_float(hooks.filter(&"hold_seconds", 0.12, [player])).is_equal(0.083)
	_ride.config().hold_seconds.clear()
	assert_float(hooks.filter(&"hold_seconds", 0.12, [player])).is_equal(0.12)


func test_the_input_asks_the_hold_and_the_run_of_the_ride() -> void:
	_lake()
	var player := _player(SHORE)
	var input := WgPlayerInput.new()
	player.add_child(input)
	player.controller = input
	_ride.ride(&"bike")
	var steps: Array[bool] = []
	player.step_started.connect(
		func(_from: Vector2i, _to: Vector2i) -> void: steps.append(player.is_running)
	)
	_world.walkers.auto_run = true
	Input.action_press("ui_down")
	player.advance(0.09)
	Input.action_release("ui_down")
	_world.walkers.auto_run = false
	# Held 0.09 s: past the bike's 0.083, short of the walk's 0.12; no running.
	assert_array(steps).is_not_empty().not_contains([true])


func test_the_surfing_player_bobs_but_not_stepping_ashore_and_on_foot_is_still() -> void:
	_lake()
	var player := _world.walker(WATER, null, World.frames(["idle_left"]))
	player.facing = RIGHT
	_world.maps.traveller = player
	_world.maps.traveller_arrived.emit(RIGHT, null)
	var sprite := player.get_node("Sprite") as Node2D
	_ride.advance(0.0)
	assert_that(player.bob_offset).is_equal(Vector2.ZERO)
	var rest := sprite.position
	_ride.surf()
	_ride.advance(0.0)
	assert_that(player.bob_offset).is_equal(Vector2(0, 1))
	assert_that(sprite.position).is_equal(rest + Vector2(0, 1))
	_ride.advance(0.25)
	assert_that(player.bob_offset).is_equal(Vector2.ZERO)
	_ride.advance(0.3)
	assert_that(player.bob_offset).is_equal(Vector2(0, -1))
	player.facing = Vector2i.LEFT
	player.step(Vector2i.LEFT)
	_ride.advance(0.0)
	assert_that(player.bob_offset).is_equal(Vector2.ZERO)


func test_no_shadow_shows_under_a_swimmer_jumping_a_ledge() -> void:
	_lake()
	var player := _world.walker(Vector2i(6, 5), null, World.frames(["idle_down", "jump_down"]))
	player.facing = DOWN
	_world.maps.traveller = player
	_world.maps.traveller_arrived.emit(DOWN, null)
	_ride.surf()
	var shadow := player.get_node("Shadow") as Sprite2D
	# A jump in place, as a list makes it.
	assert_bool(player.jump_by(Vector2i.ZERO, 0.2)).is_true()
	player.advance(0.05)
	assert_bool(shadow.visible).is_false()
	player.advance(1.0)
	assert_bool(player.step(DOWN)).is_true()
	assert_bool(player.is_jumping).is_true()
	player.advance(0.05)
	assert_bool(shadow.visible).is_false()
	# On foot, a jump shows it.
	_ride.reset()
	player.swims = false
	player.advance(1.0)
	assert_bool(player.jump_by(Vector2i.ZERO, 0.2)).is_true()
	player.advance(0.05)
	assert_bool(shadow.visible).is_true()


func test_a_sheet_set_while_surfing_stays_as_the_player_swims() -> void:
	_lake()
	var player := _player(WATER)
	var look := WgPlayerLook.new()
	look.boy[&"walk"] = _sheet()
	look.boy[&"surf"] = _sheet()
	var looks := _world.services.player_look
	looks.set_look(look)
	_ride.surf()
	looks.advance()
	var set_sheet := _sheet()
	looks.show_graphic(set_sheet)
	player.facing = DOWN
	assert_bool(player.step(DOWN)).is_true()
	looks.advance()
	player.advance(1.0)
	looks.advance()
	assert_object((player.get_node("Sprite") as WgCharacterSprite).sheet).is_same(set_sheet)


func test_the_followers_hide_while_riding_and_show_again_on_foot() -> void:
	_lake()
	var player := _player()
	var followers := _world.services.followers
	var follower := WgFollower.new()
	followers.add(follower)
	follower.set_process(false)
	assert_object(follower.get_parent()).is_same(player.get_parent())
	_ride.ride(&"bike")
	assert_bool(followers.is_shown()).is_false()
	assert_object(follower.get_parent()).is_null()
	_ride.get_off()
	assert_bool(followers.is_shown()).is_true()
	assert_object(follower.get_parent()).is_same(player.get_parent())


func test_the_ride_s_music_role_follows_the_ride() -> void:
	_lake()
	_player(WATER)
	var audio := _world.services.audio
	_ride.surf()
	assert_str(audio.map_role).is_equal("surf")
	_ride.reset()
	assert_str(audio.map_role).is_empty()
	_ride.ride(&"bike")
	assert_str(audio.map_role).is_equal("bike")


func test_the_look_shows_the_ride_s_sheet_a_bike_standing_its_stop_one() -> void:
	_lake()
	var player := _player(WATER)
	var look := WgPlayerLook.new()
	var sheets := {}
	for state: StringName in [&"walk", &"surf", &"bike", &"acro_bike", &"acro_bike_stop"]:
		sheets[state] = _sheet()
		look.boy[state] = sheets[state]
	var looks := _world.services.player_look
	looks.set_look(look)
	var sprite := player.get_node("Sprite") as WgCharacterSprite
	_ride.surf()
	looks.advance()
	assert_object(sprite.sheet).is_same(sheets[&"surf"])
	_ride.reset()
	player.place_at(SHORE)
	_ride.ride(&"bike")
	looks.advance()
	# No `bike_stop` sheet: the bike's.
	assert_object(sprite.sheet).is_same(sheets[&"bike"])
	_ride.ride(&"acro_bike")
	looks.advance()
	assert_object(sprite.sheet).is_same(sheets[&"acro_bike_stop"])
	player.facing = Vector2i.UP
	player.step(Vector2i.UP)
	looks.advance()
	assert_object(sprite.sheet).is_same(sheets[&"acro_bike"])
	_ride.get_off()
	player.advance(1.0)
	looks.advance()
	assert_object(sprite.sheet).is_same(sheets[&"walk"])


func test_the_look_shows_the_wheelie_its_drawings_played_rearing_up_and_back_down() -> void:
	_lake()
	# Drawn from its sheet from the start: the walker knows its sprite.
	var player := WgWalker.new()
	player.walkers = _world.walkers
	player.position = _world.tiles.center_of(SHORE)
	var drawn := WgCharacterSprite.new()
	drawn.name = "Sprite"
	drawn.sheet = _sheet()
	player.add_child(drawn)
	_world.maps.current.entities_node().add_child(player)
	player.set_process(false)
	player.facing = DOWN
	_world.maps.traveller = player
	_world.maps.traveller_arrived.emit(DOWN, null)
	var look := WgPlayerLook.new()
	var sheets := {}
	for state: StringName in [&"walk", &"acro_bike", &"wheelie_start", &"wheelie"]:
		sheets[state] = _sheet()
		look.boy[state] = sheets[state]
	var looks := _world.services.player_look
	looks.set_look(look)
	var sprite := player.get_node("Sprite") as WgCharacterSprite
	_ride.config().wheelie_seconds = 0.4
	_ride.ride(&"acro_bike")
	Input.action_press("run")
	_ride.advance(0.01)
	looks.advance()
	assert_object(sprite.sheet).is_same(sheets[&"wheelie_start"])
	assert_bool(player.is_sheet_animating()).is_true()
	# Its four drawings, 0.1 s each, on the row it faces (down: the first).
	var shown: Array[int] = []
	for tick in 24:
		player.advance(WgWalker.SHEET_TICK)
		if tick % 6 == 0:
			shown.append((player.get_node("Sprite") as AnimatedSprite2D).frame)
	assert_array(shown).is_equal([0, 1, 2, 3])
	_ride.advance(0.4)
	looks.advance()
	assert_object(sprite.sheet).is_same(sheets[&"wheelie"])
	assert_bool(player.is_sheet_animating()).is_false()
	Input.action_release("run")
	_ride.advance(0.01)
	looks.advance()
	assert_object(sprite.sheet).is_same(sheets[&"wheelie_start"])
	assert_int((player.get_node("Sprite") as AnimatedSprite2D).frame).is_equal(3)
	_ride.advance(0.4)
	looks.advance()
	assert_object(sprite.sheet).is_same(sheets[&"acro_bike"])
	# Off the bike while rearing up: the drawings stop with it.
	Input.action_press("run")
	_ride.advance(0.01)
	looks.advance()
	assert_bool(player.is_sheet_animating()).is_true()
	_world.hooks.run(&"blacked_out", [null])
	_ride.advance(0.01)
	looks.advance()
	assert_bool(player.is_sheet_animating()).is_false()
	assert_object(sprite.sheet).is_same(sheets[&"walk"])


func test_a_look_with_no_wheelie_sheets_shows_the_acro_bike_s() -> void:
	var look := WgPlayerLook.new()
	var acro := _sheet()
	look.boy[&"walk"] = _sheet()
	look.boy[&"acro_bike"] = acro
	assert_object(look.sheet(false, &"wheelie_start")).is_same(acro)
	assert_object(look.sheet(false, &"wheelie")).is_same(acro)
	var up := _sheet()
	look.boy[&"wheelie"] = up
	assert_object(look.sheet(false, &"wheelie_start")).is_same(up)


func test_with_no_rearing_sheet_of_its_own_no_drawings_play() -> void:
	_lake()
	var player := _player(SHORE, DOWN)
	var look := WgPlayerLook.new()
	look.boy[&"walk"] = _sheet()
	look.boy[&"acro_bike"] = _sheet()
	_world.services.player_look.set_look(look)
	_ride.config().wheelie_seconds = 0.4
	_ride.ride(&"acro_bike")
	Input.action_press("run")
	_ride.advance(0.01)
	_world.services.player_look.advance()
	assert_str(_ride.wheelie).is_equal("rising")
	assert_bool(player.is_sheet_animating()).is_false()
