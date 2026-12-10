extends GdUnitTestSuite

# The transition into a battle (feature 33, step 9): opened with its
# battle, its id the `battle` config's story value, a wild or a trainer's;
# the engine's the same for each id.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The transitions opened while `battle` is played: each `[opened with it,
## id, trainer, length]`. Its watch lets go of the battle once played: held
## on, the battle leaks at exit.
func _transitions_of(battle: WgBattle) -> Array:
	var seen := []
	var watch := func(screen_name: StringName, screen: WgScreen) -> void:
		if screen_name == &"battle_transition":
			var transition := screen as WgBattleTransition
			seen.append(
				[
					is_same(transition.battle, battle),
					transition.id(),
					transition.trainer(),
					transition.length()
				]
			)
	_world.screens.screen_opened.connect(watch)
	_world.inputs.assign(["ui_down", "ui_right", "ui_accept"])
	await _world.play(battle)
	_world.screens.screen_opened.disconnect(watch)
	return seen


func test_a_wild_battle_s_transition_is_the_config_s_story_value_s() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	_world.battles.config().transition_variable = "variable_31"
	_world.story.set_value(&"variable_31", 5)
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	assert_array(await _transitions_of(battle)).is_equal([[true, 5, false, 2.0]])


func test_without_its_story_value_the_id_stays_the_battle_s() -> void:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.setup.transition = 3
	assert_array(await _transitions_of(battle)).is_equal([[true, 3, false, 2.0]])


func test_a_trainer_s_battle_says_so_and_none_is_a_wild_one_s_default() -> void:
	var transition: WgBattleTransition = _world.screens.open(&"battle_transition")
	assert_array([transition.battle, transition.id(), transition.trainer()]).is_equal(
		[null, 0, false]
	)
	# Clear until it runs.
	assert_float((transition.get_node(transition.veil) as CanvasItem).modulate.a).is_equal(0.0)
	transition.close()
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.setup.kind = &"trainer"
	transition = _world.screens.open(&"battle_transition", {"battle": battle})
	assert_bool(transition.trainer()).is_true()
	transition.close()
