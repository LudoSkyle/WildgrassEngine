extends GdUnitTestSuite

# A rotation battle on Studio's look (feature 46): until its own look comes,
# it plays as the engine's, a rotation chosen and played through.

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	StudioBattleLook.prepare(_world)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _until(screen: WgBattleScreen, phase: StringName) -> void:
	for _step in 600:
		if screen.phase == phase:
			break
		screen.advance(0.1)
	assert_str(screen.phase).is_equal(phase)


func test_a_rotation_is_chosen_and_played_on_studio_s_look() -> void:
	(
		_world
		. add_party(
			[
				_world.make(&"plainmon", [&"tackle"], 30),
				_world.make(&"leafmon", [&"tackle"], 30),
				_world.make(&"birdmon", [&"tackle"], 30),
			]
		)
	)
	var foes := [
		_world.make(&"flamon", [&"splash"], 5),
		_world.make(&"aquamon", [&"splash"], 5),
		_world.make(&"icemon", [&"splash"], 5),
	]
	var battle := _world.battle(_world.party.all(), foes)
	var amy := WgTrainer.new()
	amy.name = "Amy"
	battle.setup.kind = &"trainer"
	battle.setup.rotation = true
	battle.setup.trainers.assign([amy])
	battle.setup.trainer_bags.assign([{}])
	battle.config.critical_rates.assign([0])
	var screen := (
		_world.screens.open(&"battle", {"battle": battle, "player": "Red"}) as WgStudioBattleScreen
	)
	screen.run()
	_until(screen, &"menu")
	var leaf: WgBattler = battle.sides[0][1]
	_world.press("ui_accept")
	_until(screen, &"moves")
	_world.press("ui_left")
	assert_object(screen._choosing).is_same(leaf)
	_world.press("ui_accept")
	_until(screen, &"menu")
	assert_object(battle.active(0)).is_same(leaf)
	assert_object(screen._shown[0]).is_same(leaf)
