extends GdUnitTestSuite

const World := preload("res://tests/support/walking_world.gd")
const T := preload("res://tests/support/tile_builder.gd")

const UP := Vector2i.UP
const RIGHT := Vector2i.RIGHT
const ACTIONS := ["ui_up", "ui_down", "ui_left", "ui_right", "run"]

var _world: World
var _added_run := false


func before_test() -> void:
	_world = World.new(self)
	_added_run = not InputMap.has_action("run")
	if _added_run:
		InputMap.add_action("run")
	# Row 5: ground, the swamp's border from column 3, deep at 5 and 6, its
	# border again at 7, ground from 8.
	var cells := {}
	for x in 10:
		cells[Vector2i(x, 5)] = T.GROUND
	for x: int in [3, 4, 7]:
		cells[Vector2i(x, 5)] = T.BOG
	for x: int in [5, 6]:
		cells[Vector2i(x, 5)] = T.DEEP_BOG
	_world.map(cells)


func after_test() -> void:
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)
	if _added_run:
		InputMap.erase_action("run")
	_world.root.free()
	_world.cleanup()


## The traveller on `cell`, facing right, drawn from a sheet of 4 columns.
func _player(cell: Vector2i, controller: WgWalkerController = null) -> WgWalker:
	var player := WgWalker.new()
	player.walkers = _world.walkers
	player.position = _world.tiles.center_of(cell)
	var drawn := WgCharacterSprite.new()
	drawn.name = "Sprite"
	drawn.sheet = _sheet()
	player.add_child(drawn)
	if controller != null:
		player.add_child(controller)
	_world.maps.current.entities_node().add_child(player)
	player.set_process(false)
	player.facing = RIGHT
	_world.maps.traveller = player
	_world.maps.traveller_arrived.emit(RIGHT, null)
	return player


## A look with a sheet of its own for each of `states`.
func _look(states: Array[StringName]) -> Dictionary:
	var look := WgPlayerLook.new()
	var sheets := {}
	for state: StringName in states:
		sheets[state] = _sheet()
		look.boy[state] = sheets[state]
	_world.services.player_look.set_look(look)
	return sheets


## Advances `player` and the look by `ticks` of 60 a second.
func _ticks(player: WgWalker, ticks: int) -> void:
	for _tick in ticks:
		player.advance(WgWalker.SHEET_TICK)
		_world.services.player_look.advance()


func _held(player: WgWalker, action: String, ticks: int) -> void:
	Input.action_press(action)
	_ticks(player, ticks)
	Input.action_release(action)


static func _sheet() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))


func test_a_swamp_slows_every_walker_running_or_not_its_legs_keeping_their_pace() -> void:
	var movement := _world.walkers.movement()
	var walker := _world.walker(Vector2i(2, 5), null, World.frames(["walk_right", "run_right"]))
	walker.facing = RIGHT
	assert_bool(walker.step(RIGHT)).is_true()
	assert_float(walker.step_pace).is_equal(movement.swamp_paces[0])
	assert_int(walker.swamp).is_equal(1)
	walker.advance(0.01)
	var sprite := walker.get_node("Sprite") as AnimatedSprite2D
	# Its legs at the walk's cadence, as on the ground.
	assert_float(sprite.speed_scale).is_equal(1.0)
	walker.advance(1.0)
	assert_bool(walker.step(RIGHT, true)).is_true()
	assert_float(walker.step_pace).is_equal(movement.swamp_paces[0])
	walker.advance(0.01)
	assert_str(sprite.animation).is_equal("run_right")
	assert_float(sprite.speed_scale).is_equal(1.0)
	walker.advance(1.0)
	assert_bool(walker.step(RIGHT)).is_true()
	assert_float(walker.step_pace).is_equal(movement.swamp_paces[1])
	assert_int(walker.swamp).is_equal(2)
	walker.advance(2.0)
	walker.place_at(Vector2i(7, 5))
	assert_bool(walker.step(RIGHT)).is_true()
	assert_float(walker.step_pace).is_equal(movement.walk_pace)
	assert_int(walker.swamp).is_equal(0)


func test_in_a_swamp_its_shadow_does_not_show_and_its_own_choice_is_kept() -> void:
	var walker := _world.walker(Vector2i(3, 5), null, World.frames(["jump_down"]))
	var shadow := walker.get_node("Shadow") as Sprite2D
	assert_bool(walker.jump_by(Vector2i.ZERO, 0.2)).is_true()
	walker.advance(0.05)
	assert_bool(shadow.visible).is_false()
	walker.advance(1.0)
	walker.place_at(Vector2i(1, 5))
	assert_bool(walker.jump_by(Vector2i.ZERO, 0.2)).is_true()
	walker.advance(0.05)
	assert_bool(walker.shadow_shown).is_true()
	assert_bool(shadow.visible).is_true()


func test_the_player_shows_its_swamp_sheets_walking_or_running() -> void:
	var sheets := _look([&"walk", &"run", &"swamp", &"swamp_run", &"sinking"])
	var player := _player(Vector2i(2, 5))
	var sprite := player.get_node("Sprite") as WgCharacterSprite
	var looks := _world.services.player_look
	player.step(RIGHT)
	_ticks(player, 1)
	assert_object(sprite.sheet).is_same(sheets[&"swamp"])
	player.advance(1.0)
	player.step(RIGHT, true)
	_ticks(player, 1)
	assert_object(sprite.sheet).is_same(sheets[&"swamp_run"])
	player.advance(1.0)
	looks.advance()
	# Stopped, it stands as it walks there.
	assert_object(sprite.sheet).is_same(sheets[&"swamp"])


func test_into_the_deep_swamp_it_sinks_once_arrived_its_drawings_3_to_0() -> void:
	var sheets := _look([&"walk", &"swamp", &"sinking"])
	var player := _player(Vector2i(3, 5))
	var sprite := player.get_node("Sprite") as WgCharacterSprite
	player.step(RIGHT)
	_ticks(player, 40)
	player.step(RIGHT)
	_ticks(player, 1)
	# Under way, the sheet it came with.
	assert_object(sprite.sheet).is_same(sheets[&"swamp"])
	_ticks(player, roundi(60.0 / _world.walkers.movement().swamp_paces[1]))
	assert_bool(player.is_moving).is_false()
	assert_object(sprite.sheet).is_same(sheets[&"sinking"])
	assert_bool(player.waits_for_sheet()).is_true()
	var shown: Array[int] = []
	for tick in 24:
		if tick % 6 == 0:
			shown.append((player.get_node("Sprite") as AnimatedSprite2D).frame)
		_ticks(player, 1)
	assert_array(shown).is_equal([3, 2, 1, 0])
	assert_bool(player.waits_for_sheet()).is_false()
	assert_int((player.get_node("Sprite") as AnimatedSprite2D).frame).is_equal(0)
	# Deeper on, no new sinking.
	player.step(RIGHT)
	_ticks(player, 70)
	assert_bool(player.is_sheet_animating()).is_false()
	assert_object(sprite.sheet).is_same(sheets[&"sinking"])


func test_out_of_the_deep_swamp_the_step_waits_while_it_rises_its_drawings_0_to_3() -> void:
	var sheets := _look([&"walk", &"swamp", &"sinking"])
	var player := _player(Vector2i(5, 5))
	var sprite := player.get_node("Sprite") as WgCharacterSprite
	player.step(RIGHT)
	_ticks(player, 70)
	var start := player.global_position
	player.step(RIGHT)
	var shown: Array[int] = []
	for tick in 24:
		if tick % 6 == 0:
			shown.append((player.get_node("Sprite") as AnimatedSprite2D).frame)
			assert_object(sprite.sheet).is_same(sheets[&"sinking"])
		_ticks(player, 1)
	assert_array(shown).is_equal([0, 1, 2, 3])
	assert_vector(player.global_position).is_equal(start)
	_ticks(player, 2)
	assert_float(player.global_position.x).is_greater(start.x)
	assert_object(sprite.sheet).is_same(sheets[&"swamp"])


func test_without_a_sinking_sheet_nothing_sinks_nor_waits() -> void:
	_look([&"walk"])
	var player := _player(Vector2i(4, 5))
	player.step(RIGHT)
	_ticks(player, 70)
	assert_bool(player.is_sheet_animating()).is_false()
	var start := player.global_position
	player.step(RIGHT)
	player.step(RIGHT)
	_ticks(player, 2)
	assert_float(player.global_position.x).is_greater(start.x)


func test_stuck_in_the_deep_swamp_turns_it_does_not_face_free_it() -> void:
	var movement := _world.walkers.movement()
	movement.swamp_stuck_chance = 1.0
	movement.swamp_stuck_turns = Vector2i(3, 3)
	var player := _player(Vector2i(4, 5), WgPlayerInput.new())
	player.advance(0.01)
	player.step(RIGHT)
	player.advance(2.0)
	assert_vector(player.cell).is_equal(Vector2i(5, 5))
	# Facing it already: held, nothing counts, it stays.
	_held(player, "ui_right", 60)
	assert_vector(player.cell).is_equal(Vector2i(5, 5))
	# Another key held only turns it, and counts once.
	_held(player, "ui_up", 60)
	assert_vector(player.facing).is_equal(UP)
	assert_vector(player.cell).is_equal(Vector2i(5, 5))
	_held(player, "ui_right", 60)
	assert_vector(player.facing).is_equal(RIGHT)
	assert_bool(player.is_moving).is_false()
	assert_vector(player.cell).is_equal(Vector2i(5, 5))
	# The third turn frees it.
	_held(player, "ui_up", 1)
	_held(player, "ui_right", 60)
	assert_bool(player.is_moving or player.cell != Vector2i(5, 5)).is_true()


func test_the_walkers_chance_holds_the_player_as_the_config_says() -> void:
	var movement := _world.walkers.movement()
	movement.swamp_stuck_chance = 0.0
	var player := _player(Vector2i(4, 5), WgPlayerInput.new())
	player.advance(0.01)
	player.step(RIGHT)
	player.advance(2.0)
	Input.action_press("ui_right")
	player.advance(0.5)
	assert_bool(player.is_moving or player.cell != Vector2i(5, 5)).is_true()
	# Seeded, the same chance gives the same turns.
	var first := RandomNumberGenerator.new()
	_world.walkers.seed(7)
	first.seed = 7
	assert_int(_world.walkers.random.randi()).is_equal(first.randi())


func test_the_swamp_s_config_is_checked() -> void:
	var movement := WgMovementConfig.new()
	var problems := (
		movement
		. load_data(
			{
				"swamp_paces": [0.0, 1.5],
				"swamp_stuck_chance": 2.0,
				"swamp_stuck_turns": {"x": 5, "y": 3},
			},
			"test"
		)
	)
	assert_int(problems.size()).is_equal(3)
	assert_array(movement.swamp_paces).is_equal([movement.walk_pace, 1.5])
	assert_float(movement.swamp_stuck_chance).is_equal(1.0)
	assert_vector(movement.swamp_stuck_turns).is_equal(Vector2i(4, 7))
	assert_float(movement.swamp_pace(3)).is_equal(0.0)
	assert_float(movement.swamp_pace(0)).is_equal(0.0)
	assert_float(movement.swamp_pace(2)).is_equal(1.5)
