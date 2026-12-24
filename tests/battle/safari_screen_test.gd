extends GdUnitTestSuite

# A Safari battle on the battle screen (feature 53): its menu, its keys,
# what it throws, and a wild battle started as one.

const World := preload("res://tests/support/battle_screen_world.gd")
const Safari := preload("res://addons/wildgrass/battle/battle_screen_safari.gd")

var _world: World
var _ball: WgItem
var _screen: WgBattleScreen


func before_test() -> void:
	_world = World.new(self)
	for species: WgSpecies in _world.species.all():
		species.forms[0].catch_rate = 45
	_ball = WgItem.new()
	_ball.id = &"safari_ball"
	_ball.kind = &"ball"
	_ball.name = "Safari Ball"
	_ball.battle_usable = true
	_ball.data = {"catch_rate": 1.5}
	_world.items.register(_ball)
	_world.bag.add(&"safari_ball", 5)
	_world.opened = func(screen: WgBattleScreen) -> void: _screen = screen
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 30)])


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle as a Safari one, `more` in what was found.
func _play(inputs: Array, more := {}) -> StringName:
	_world.inputs.assign(inputs)
	var found := {"species": &"flamon", "level": 5, "nature": &"hardy", "safari": true}
	found.merge(more, true)
	return await _world.run(func() -> StringName: return await _world.battles.start_wild(found))


## The screen on a Safari battle's menu.
func _on_the_menu(change := Callable()) -> WgBattleScreen:
	var setup := WgBattleSetup.wild(_world.party.all(), [_world.make(&"flamon", [&"tackle"], 5)])
	setup.safari = true
	if change.is_valid():
		change.call(setup)
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	var screen: WgBattleScreen = _world.screens.open(&"battle", {"battle": battle, "player": "Red"})
	screen.said.connect(func(text: String) -> void: _world.heard.append(text))
	screen.run()
	_until(screen, &"menu")
	return screen


func _until(screen: WgBattleScreen, phase: StringName) -> void:
	for _step in 400:
		if screen.phase == phase:
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(phase)


func _thrown(screen: WgBattleScreen) -> Sprite2D:
	for child in screen.get_children():
		if child is Safari._Thrown and not child.is_queued_for_deletion():
			return child
	return null


func test_the_menu_offers_ball_bait_mud_and_run_to_the_player() -> void:
	var screen := _on_the_menu()
	var texts := screen.menu_labels.map(
		func(path: NodePath) -> String: return (screen.get_node(path) as Label).text
	)
	assert_array(texts).is_equal(["BALL", "BAIT", "MUD", "RUN"])
	assert_str((screen.get_node(screen.prompt) as Label).text).is_equal("What will Red do?")
	assert_bool(screen._bar(0).visible).is_false()
	assert_object(screen._shown[0]).is_null()
	assert_object(screen._shown[1]).is_same(screen.battle.active(1))


func test_run_ends_it_and_the_party_leaves_as_it_entered() -> void:
	var own: WgPokemon = _world.party.all()[0]
	own.hp = 7
	own.status = &"poison"
	var before := own.to_data()
	assert_str(await _play(["ui_down", "ui_right", "ui_accept"])).is_equal("fled")
	assert_array(_world.heard).contains(["You got away safely!"])
	assert_dict(own.to_data()).is_equal(before)
	assert_int(_world.party.all().size()).is_equal(1)


func test_run_works_in_a_place_nobody_flees_from() -> void:
	_world.battles.config().no_escape_flag = "stuck"
	_world.story.set_flag(&"stuck")
	assert_str(await _play(["ui_down", "ui_right", "ui_accept"])).is_equal("fled")


func test_the_ball_catches_and_the_pokemon_joins_the_party() -> void:
	_ball.data["always"] = true
	assert_str(await _play(["ui_accept", "ui_down", "ui_accept"])).is_equal("caught")
	assert_int(_world.bag.count(&"safari_ball")).is_equal(4)
	assert_int(_world.party.all().size()).is_equal(2)
	assert_str((_world.party.all()[1] as WgPokemon).species).is_equal("flamon")


func test_a_wild_battle_is_a_safari_one_only_if_asked_and_one_against_one() -> void:
	var others := [{"species": &"aquamon", "level": 5, "nature": &"hardy"}]
	await _play(["ui_down", "ui_right", "ui_accept"], {"others": others})
	var setup := _screen.battle.setup
	assert_array([setup.safari, setup.double, setup.sides[1].size()]).is_equal([true, false, 1])
	await _play(["ui_down", "ui_right", "ui_accept"], {"safari": false})
	assert_bool(_screen.battle.setup.safari).is_false()


func test_the_last_item_s_key_and_the_bars_key_say_how_many_balls_are_left() -> void:
	var screen := _on_the_menu()
	for key: String in ["ui_focus_next", "ui_focus_prev"]:
		_world.heard.clear()
		_world.press(key)
		_until(screen, &"menu")
		assert_int(_world.heard.size()).is_equal(1)
		assert_str(_world.heard[0]).is_equal("You have 5 Safari Balls left!")
		assert_bool(screen.battle.has_chosen()).is_false()
	_world.bag.remove(&"safari_ball", 5)
	_world.heard.clear()
	_world.press("ui_focus_next")
	_until(screen, &"menu")
	assert_array(_world.heard).is_equal(["You have no Safari Balls left!"])


func test_cancel_on_the_menu_changes_nothing() -> void:
	var screen := _on_the_menu()
	_world.press("ui_cancel")
	screen.advance(0.1)
	assert_str(screen.phase).is_equal(&"menu")


func test_the_bait_flies_in_an_arc_from_the_player_to_the_pokemon() -> void:
	var drawn := ImageTexture.create_from_image(Image.create(16, 112, false, Image.FORMAT_RGBA8))
	var screen := _on_the_menu(func(setup: WgBattleSetup) -> void: setup.bait_picture = drawn)
	_world.press("ui_right")
	_world.press("ui_accept")
	var places: Array[Vector2] = []
	var frames: Array[int] = []
	for _step in 40:
		screen.advance(0.05)
		var flying := _thrown(screen)
		if flying != null:
			assert_object(flying.texture).is_same(drawn)
			assert_int(flying.vframes).is_equal(7)
			places.append(flying.position)
			frames.append(flying.frame)
		elif not places.is_empty():
			break
	assert_that(places[-1]).is_equal(screen._anchor(1) + Safari.HIT)
	assert_int(frames[-1]).is_equal(6)
	# Over both ends on its way.
	var highest: float = places.reduce(
		func(top: float, at: Vector2) -> float: return minf(top, at.y), 999.0
	)
	assert_float(highest).is_less(places[-1].y - 20.0)
	assert_float(places[0].x).is_less(places[-1].x)
	assert_object(_thrown(screen)).is_null()


func test_the_mud_without_a_picture_is_a_plain_round_shape() -> void:
	var screen := _on_the_menu()
	_world.press("ui_down")
	_world.press("ui_accept")
	for _step in 20:
		if _thrown(screen) != null:
			break
		screen.advance(0.05)
	var flying := _thrown(screen) as Safari._Thrown
	assert_object(flying.texture).is_null()
	assert_that(flying.color).is_equal(Safari.COLORS[&"mud"])
	# The menu gone meanwhile.
	assert_bool(screen._node(screen.menu).visible).is_false()
	assert_bool(screen._node(screen.prompt).visible).is_false()


func test_the_player_s_picture_plays_its_throw_then_stands_again() -> void:
	var drawn := ImageTexture.create_from_image(Image.create(64, 320, false, Image.FORMAT_RGBA8))
	var screen := _on_the_menu(func(setup: WgBattleSetup) -> void: setup.player_picture = drawn)
	var hand := screen.get_node(screen.player_sprite) as Sprite2D
	assert_bool(hand.visible).is_true()
	assert_int(hand.frame).is_equal(0)
	_world.press("ui_right")
	_world.press("ui_accept")
	var frames: Array[int] = []
	for _step in 60:
		screen.advance(0.05)
		if frames.is_empty() or frames[-1] != hand.frame:
			frames.append(hand.frame)
		if _thrown(screen) == null and frames.size() > 2:
			break
	assert_array(frames).is_equal([1, 2, 3, 4, 0])
	assert_bool(hand.visible).is_true()


func test_the_pictures_thrown_are_the_config_s_unless_the_battle_gives_its_own() -> void:
	var path := _world.sandbox.root + "bait.png"
	Image.create(16, 112, false, Image.FORMAT_RGBA8).save_png(path)
	_world.battles.safari_config().bait_picture = path
	await _play(["ui_down", "ui_right", "ui_accept"])
	assert_object(_screen.battle.setup.bait_picture).is_not_null()
	assert_object(_screen.battle.setup.mud_picture).is_null()
