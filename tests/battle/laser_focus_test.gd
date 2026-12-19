extends GdUnitTestSuite

# Laser Focus (design 39): its user's moves are critical hits till the end
# of the next turn.

const World := preload("res://tests/support/battle_world.gd")
const LaserFocus := preload("res://addons/wildgrass/battle/effects/laser_focus.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A wild battle, started, nothing said yet, no critical hit drawn: the
## player's `own` (made, or a plainmon knowing Laser Focus, Tackle and
## Double Kick), faster, against a plainmon with `foe_ability`, its moves
## `foe_moves`.
func _battle(own: Array = [], foe_ability := &"", foe_moves: Array = [&"splash"]) -> WgBattle:
	if own.is_empty():
		own = [_world.make(&"plainmon", [&"laser_focus", &"tackle", &"double_kick"])]
	var foe := _world.make(&"plainmon", foe_moves, 50, {"ability": foe_ability})
	var battle := _world.battle(own, [foe], 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's move `slot`: what is said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_it_focuses_then_the_next_turn_s_moves_are_critical_hits() -> void:
	var battle := _battle()
	var said := _turn(battle)
	assert_int(said.find("wg.battle.laser_focus")).is_greater(said.find("wg.battle.used"))
	assert_array(said).not_contains(["wg.battle.critical"])
	# Both kicks critical.
	said = _turn(battle, 2)
	assert_int(said.count("wg.battle.critical")).is_equal(2)
	# Gone at that turn's end.
	assert_object(battle.active(0).effect(&"laser_focus")).is_null()
	assert_array(_turn(battle, 1)).not_contains(["wg.battle.critical"])


func test_a_foe_s_words_and_its_holder_s_moves_only() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"splash"])], &"", [&"laser_focus"])
	assert_array(_turn(battle)).contains(["wg.battle.laser_focus.wild"])
	# The foe focused: its Tackle is critical.
	battle = _battle([_world.make(&"plainmon", [&"splash"])], &"", [&"tackle"])
	battle.active(1).add_effect(LaserFocus.new())
	assert_array(_turn(battle)).contains(["wg.battle.critical"])
	# The player's focused: the foe's Tackle on it is not.
	battle = _battle([_world.make(&"plainmon", [&"splash"])], &"", [&"tackle"])
	battle.active(0).add_effect(LaserFocus.new())
	assert_array(_turn(battle)).not_contains(["wg.battle.critical"])


func test_shell_armor_keeps_it_off() -> void:
	var battle := _battle([], &"shell_armor")
	battle.active(0).add_effect(LaserFocus.new())
	assert_array(_turn(battle, 1)).not_contains(["wg.battle.critical"])


func test_baton_pass_passes_it_anew() -> void:
	var own := [_world.make(&"plainmon", [&"baton_pass"]), _world.make(&"leafmon", [&"tackle"])]
	var battle := _battle(own)
	var focus := LaserFocus.new()
	battle.active(0).add_effect(focus)
	focus.counter = 1
	_turn(battle)
	battle.replace(1)
	# Two turns anew, one less at this turn's end.
	assert_int(battle.active(0).effect(&"laser_focus").counter).is_equal(1)
