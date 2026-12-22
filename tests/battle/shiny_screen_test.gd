extends GdUnitTestSuite

# A shiny Pokémon's sparkles as it comes into battle (BTL-241 to 243), at
# the reference's times: with its cry when it slides or glides in, once
# still when it comes out of its ball; over its picture, the battle going
# on meanwhile.

const World := preload("res://tests/support/battle_screen_world.gd")

## A tick of the screen's clock.
const TICK := 0.05
## The sparkles of the tests: 30 frames, 1.5 seconds.
const FRAMES := 30

var _world: World
## The animations' folder in the sandbox.
var _folder := ""


func before_test() -> void:
	_world = World.new(self)
	_world.sandbox.set_setting("wildgrass/paths/graphics", _world.sandbox.root + "graphics/")
	_folder = _world.sandbox.root + "graphics/animations/"
	DirAccess.make_dir_recursive_absolute(_folder)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The sparkles, `effects.shiny`: a cell at (-5, 20) from the foot and one
## that would move the Pokémon's picture, its timings that would flash and
## hide it; `row` its name in the table.
func _sparkles(row := "shiny") -> void:
	var animation := WgBattleAnimation.new()
	var image := Image.create(192, 192, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	animation.sheet = ImageTexture.create_from_image(image)
	animation.anchor = WgBattleAnimation.Anchor.FOOT
	animation.reverse = WgBattleAnimation.Reverse.NEVER
	var user := WgBattleAnimation.Focus.USER
	var frame := WgBattleAnimation.cell_of(0, Vector2(-5, 20), user)
	frame.append_array(
		WgBattleAnimation.cell_of(WgBattleAnimation.USER_PICTURE, Vector2(40, 0), user)
	)
	for _at in FRAMES:
		animation.frames.append(frame)
	for flash: String in ["picture", "hide"]:
		animation.timings.append({"frame": 0, "flash": flash, "seconds": 1.4})
	ResourceSaver.save(animation, _folder + row + ".tres")
	_world.sandbox.write_json(
		"config/battle_animations.json", {"effects": {"shiny": row + ".tres"}}
	)


## The screen open on a wild battle, Plainmon's shininess and the foe's.
func _open(own: bool, foe: bool) -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50, {"shiny": own})])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5, {"shiny": foe}))
	return _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen


## The cells of the sparkles shown on `screen`: each `[position, rotation]`.
static func _cells(screen: WgBattleScreen) -> Array:
	var cells := []
	for layer in screen.get_children():
		if not layer.name.begins_with("Beside") or layer.is_queued_for_deletion():
			continue
		for sprite: Sprite2D in layer.get_children():
			if sprite.visible:
				cells.append([sprite.position, sprite.rotation_degrees])
	return cells


## Sends out the Pokémon of `side`, `ticks` ticks: the tick of each sound,
## the first and last tick with cells, the tick it was done.
func _sent(screen: WgBattleScreen, side: int, ticks := 60) -> Dictionary:
	_world.fake_audio.played.clear()
	var event := WgBattleEvent.of(&"send_out", screen.battle.sides[side][0])
	var done := [false]
	var sending := func() -> void:
		await screen._send_out(event)
		done[0] = true
	sending.call()
	var heard := []
	var seen := {"heard": heard, "from": -1, "to": -1, "done": -1}
	var before := 0
	for tick in ticks:
		if tick > 0:
			screen.advance(TICK)
		var played := _world.fake_audio.played
		for sound: String in played.slice(before):
			heard.append([tick, sound])
		before = played.size()
		if not _cells(screen).is_empty():
			seen["to"] = tick
			if seen["from"] < 0:
				seen["from"] = tick
		if done[0] and seen["done"] < 0:
			seen["done"] = tick
	return seen


func test_a_shiny_wild_foe_sparkles_as_it_cries_once_it_slid_in() -> void:
	_sparkles()
	var seen := _sent(_open(false, true), 1)
	assert_array(seen["heard"]).is_equal([[16, "cry flamon"], [16, "play shiny"]])
	assert_int(seen["from"]).is_equal(16)
	# The battle goes on at once.
	assert_int(seen["done"]).is_equal(16)
	# 1.5 seconds.
	assert_int(seen["to"]).is_equal(16 + FRAMES - 1)


func test_out_of_its_ball_a_shiny_sparkles_once_still_on_both_sides() -> void:
	_sparkles()
	var screen := _open(true, true)
	screen.battle.turn = 1
	var own := _sent(screen, 0)
	assert_array((own["heard"] as Array).slice(2)).is_equal(
		[[14, "cry plainmon"], [20, "play shiny"]]
	)
	assert_array([own["from"], own["done"], own["to"]]).is_equal([20, 20, 20 + FRAMES - 1])
	var foe := _sent(screen, 1)
	assert_array((foe["heard"] as Array).slice(1)).is_equal([[8, "cry flamon"], [14, "play shiny"]])
	assert_array([foe["from"], foe["done"], foe["to"]]).is_equal([14, 14, 14 + FRAMES - 1])


func test_a_foe_without_a_ball_sparkles_as_it_cries() -> void:
	_sparkles()
	var screen := _open(false, true)
	screen.battle.turn = 1
	screen.battle.setup.foe_without_ball = true
	var seen := _sent(screen, 1)
	assert_array(seen["heard"]).is_equal([[2, "cry flamon"], [2, "play shiny"]])
	assert_array([seen["from"], seen["done"]]).is_equal([2, 8])


func test_one_not_shiny_neither_sparkles_nor_sounds() -> void:
	_sparkles()
	var screen := _open(false, false)
	for side in 2:
		var seen := _sent(screen, side)
		assert_str(str(seen["heard"])).not_contains("shiny")
		assert_int(seen["from"]).is_equal(-1)


func test_nothing_named_the_sound_alone() -> void:
	var seen := _sent(_open(false, true), 1)
	assert_array(seen["heard"]).is_equal([[16, "cry flamon"], [16, "play shiny"]])
	assert_int(seen["from"]).is_equal(-1)
	assert_str(WgAudioConfig.ROLES.get("shiny", "")).is_equal("effect")


func test_an_illusion_sparkles_if_the_pokemon_it_shows_is_shiny() -> void:
	_sparkles()
	var screen := _open(false, true)
	var plain := _world.make(&"plainmon")
	var shiny := _world.make(&"plainmon", [&"tackle"], 50, {"shiny": true})
	screen._looks[screen.battle.sides[1][0]] = {"look": plain}
	assert_str(str(_sent(screen, 1)["heard"])).not_contains("shiny")
	screen._looks[screen.battle.sides[0][0]] = {"look": shiny}
	assert_str(str(_sent(screen, 0)["heard"])).contains("play shiny")


func test_the_sparkles_stand_on_the_pokemon_s_foot_its_picture_left_alone() -> void:
	_sparkles()
	var screen := _open(true, true)
	screen.battle.turn = 1
	for side in 2:
		_sent(screen, side, 25)
		var sprite := screen._picture(side)
		var foot := screen._anchor(side)
		# A cell 192 high, its bottom at (-5, 20) from the foot.
		assert_array(_cells(screen)).is_equal([[foot + Vector2(-5, 20 - 96), 0.0]])
		# Neither moved, flashed nor hidden while they play…
		assert_vector(sprite.position).is_equal(foot)
		assert_bool(sprite.visible).is_true()
		assert_bool(sprite.material is ShaderMaterial).is_false()
		# … nor put back once they are over, had it moved or gone meanwhile.
		sprite.visible = false
		sprite.position = foot + Vector2(7, 0)
		for _tick in FRAMES:
			screen.advance(TICK)
		assert_array(_cells(screen)).is_empty()
		assert_bool(sprite.visible).is_false()
		assert_vector(sprite.position).is_equal(foot + Vector2(7, 0))


func test_two_shinies_sparkle_together_each_over_the_pictures() -> void:
	_sparkles()
	var screen := _open(true, true)
	screen.battle.turn = 1
	var battlers: Array[WgBattler] = [screen.battle.sides[0][0], screen.battle.sides[1][0]]
	for side in 2:
		screen._shown[side] = battlers[side]
		screen._animations.sparkle(battlers[side])
	assert_int(_cells(screen).size()).is_equal(2)
	for layer in screen.get_children():
		if layer.name.begins_with("Beside"):
			for side in 2:
				assert_int(layer.get_index()).is_greater(screen._picture(side).get_index())
				assert_int(layer.get_index()).is_less(screen._bar(side).get_index())
	for _tick in FRAMES:
		screen.advance(TICK)
	await await_idle_frame()
	for layer in screen.get_children():
		assert_bool(layer.name.begins_with("Beside")).is_false()


func test_the_sparkles_end_as_their_pokemon_leaves() -> void:
	_sparkles()
	var screen := _open(true, false)
	screen.battle.turn = 1
	_sent(screen, 0, 25)
	assert_int(_cells(screen).size()).is_equal(1)
	screen._shown[0] = null
	screen.advance(TICK)
	assert_array(_cells(screen)).is_empty()


func test_a_scene_sparkles_too_and_ends_as_its_pokemon_leaves() -> void:
	var root := WgBattleAnimationScene.new()
	var animator := AnimationPlayer.new()
	animator.name = "AnimationPlayer"
	var animation := Animation.new()
	animation.length = 1.5
	var library := AnimationLibrary.new()
	library.add_animation(&"player", animation)
	animator.add_animation_library(&"", library)
	root.add_child(animator)
	animator.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	ResourceSaver.save(scene, _folder + "shiny.tscn")
	_world.sandbox.write_json("config/battle_animations.json", {"effects": {"shiny": "shiny.tscn"}})
	var screen := _open(true, false)
	var battler: WgBattler = screen.battle.sides[0][0]
	screen._shown[0] = battler
	screen._animations.sparkle(battler)
	screen.advance(TICK)
	var layer := screen.get_node_or_null(^"Beside")
	assert_object(layer).is_not_null()
	assert_int(layer.get_child_count()).is_equal(1)
	screen._shown[0] = null
	screen.advance(TICK)
	assert_bool(layer.is_queued_for_deletion()).is_true()


func test_the_sparkles_file_is_read_with_the_events_sending_a_shiny_out() -> void:
	_sparkles()
	var screen := _open(true, false)
	var asked := screen._animations._asked
	asked.clear()
	var plain: Array[WgBattleEvent] = [
		WgBattleEvent.of(&"send_out", screen.battle.sides[1][0]),
	]
	screen._animations.prepare(plain)
	assert_dict(asked).is_empty()
	var shiny: Array[WgBattleEvent] = [
		WgBattleEvent.of(&"send_out", screen.battle.sides[0][0]),
	]
	screen._animations.prepare(shiny)
	assert_array(asked.keys()).is_equal([_folder + "shiny.tres"])


func test_a_screen_closed_while_it_sparkles_lets_go() -> void:
	_sparkles()
	var screen := _open(true, false)
	screen.battle.turn = 1
	_sent(screen, 0, 25)
	var kept: WeakRef = weakref(screen._animations)
	screen.close()
	await await_idle_frame()
	await await_idle_frame()
	assert_object(kept.get_ref()).is_null()
