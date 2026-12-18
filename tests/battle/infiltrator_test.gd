extends GdUnitTestSuite

# Infiltrator (design 39): past the doll with any move, as the main games,
# through the doll's test (`meets()` of the substitute); past Mist too. The
# walls and the blows past the doll are tested with them.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started wild battle, no critical hit, the player's Pokémon knowing
## `own` and faster, the foe `foe`, with Infiltrator.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle([_world.make(&"plainmon", own)], [_world.make(&"plainmon", foe)], 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	(battle.sides[1][0] as WgBattler).ability = &"infiltrator"
	battle.events.clear()
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## `battler` behind a doll of 1000 HP: the doll.
func _doll(battle: WgBattle, battler: WgBattler) -> Substitute:
	var doll := Substitute.new(battle, battler)
	doll.hp = 1000
	battler.add_effect(doll)
	return doll


func test_the_doll_s_test_meets_no_move_of_an_infiltrator() -> void:
	var battle := _battle([&"splash"], [&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_doll(battle, own)
	for id: StringName in [&"tackle", &"thunder_wave", &"growl"]:
		assert_bool(Substitute.meets(foe, own, _world.moves.find(id))).is_false()
	foe.ability = &""
	assert_bool(Substitute.meets(foe, own, _world.moves.find(&"tackle"))).is_true()


func test_an_infiltrator_s_status_move_reaches_one_behind_a_doll_as_the_main_games() -> void:
	var battle := _battle([&"splash"], [&"thunder_wave"])
	_world.moves.find(&"thunder_wave").accuracy = 0
	var own: WgBattler = battle.sides[0][0]
	_doll(battle, own)
	var said := World.keys(_turn(battle))
	assert_array(said).not_contains(["wg.battle.failed_to_affect"])
	assert_str(String(own.status)).is_equal("paralysis")


func test_an_infiltrator_s_confusion_reaches_one_behind_a_doll() -> void:
	var battle := _battle([&"splash"], [&"confuse_ray"])
	var own: WgBattler = battle.sides[0][0]
	_doll(battle, own)
	_turn(battle)
	assert_object(own.effect(&"confusion")).is_not_null()


func test_an_infiltrator_s_stat_move_lowers_one_behind_a_doll() -> void:
	var battle := _battle([&"splash"], [&"growl"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_doll(battle, own)
	var said := World.keys(_turn(battle))
	assert_array(said).not_contains(["wg.battle.failed"])
	assert_int(own.stages[&"attack"]).is_equal(-1)
	var growl := _world.moves.find(&"growl")
	assert_bool(BattleStatuses.change_stage(battle, own, &"attack", -1, foe, growl)).is_true()
	assert_int(own.stages[&"attack"]).is_equal(-2)


func test_an_infiltrator_s_blow_past_the_doll_carries_its_added_effect() -> void:
	var battle := _battle([&"splash"], [&"ember"])
	_world.moves.find(&"ember").effect_chance = 100
	var own: WgBattler = battle.sides[0][0]
	var doll := _doll(battle, own)
	_turn(battle)
	assert_int(own.hp).is_less(own.max_hp)
	assert_int(doll.hp).is_equal(1000)
	assert_str(String(own.status)).is_equal("burn")


func test_an_infiltrator_s_yawn_makes_one_behind_a_doll_drowsy() -> void:
	var battle := _battle([&"splash"], [&"yawn"])
	var own: WgBattler = battle.sides[0][0]
	_doll(battle, own)
	var said := World.keys(_turn(battle))
	assert_array(said).contains(["wg.battle.yawn.drowsy"])
	assert_object(own.effect(&"drowsiness")).is_not_null()


func test_an_infiltrator_lowers_stats_past_mist_as_the_main_games() -> void:
	var battle := _battle([&"splash"], [&"growl"])
	var own: WgBattler = battle.sides[0][0]
	battle.side_effects[0].append(Mist.new(battle, 0))
	var said := World.keys(_turn(battle))
	assert_array(said).not_contains(["wg.battle.mist.protected"])
	assert_int(own.stages[&"attack"]).is_equal(-1)
	# Another, without it: Mist protects.
	(battle.sides[1][0] as WgBattler).ability = &""
	said = World.keys(_turn(battle))
	assert_array(said).contains(["wg.battle.mist.protected"])
	assert_int(own.stages[&"attack"]).is_equal(-1)
