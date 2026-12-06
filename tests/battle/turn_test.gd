extends GdUnitTestSuite

# A turn's order (feature 33): switches first, then moves by priority, then
# speed as it counts now (stages, paralysis), a tie drawn; the PP and
# Struggle.

const World := preload("res://tests/support/battle_world.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle: the player's `own` against the wild `foe`.
func _battle(own: Array, foe: Array, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed)
	battle.start()
	return battle


## Who acted, in order: "used" for the player's, "used.wild" for the foe's,
## and the player's switch.
func _acted(battle: WgBattle, choice: WgBattleChoice) -> Array[String]:
	battle.choose(choice)
	var acted: Array[String] = []
	for key in World.keys(battle.play_turn()):
		if key.begins_with("wg.battle.used") or key.begins_with("wg.battle.come_back"):
			acted.append(key.trim_prefix("wg.battle."))
	return acted


func test_the_faster_acts_first_its_stages_counted() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"flamon")])
	battle.sides[0][0].stages[&"speed"] = 1
	assert_array(_acted(battle, WgBattleChoice.use(0))).is_equal(["used", "used.wild"])
	battle.sides[0][0].stages[&"speed"] = 0
	battle.sides[1][0].stages[&"speed"] = 1
	assert_array(_acted(battle, WgBattleChoice.use(0))).is_equal(["used.wild", "used"])


func test_a_higher_priority_acts_first_whatever_the_speed() -> void:
	var battle := _battle([_world.make(&"plainmon", [&"quick_attack"])], [_world.make(&"flamon")])
	battle.sides[1][0].stages[&"speed"] = 6
	assert_array(_acted(battle, WgBattleChoice.use(0))).is_equal(["used", "used.wild"])


func test_paralysis_slows_down_but_with_quick_feet() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"flamon")])
	battle.config.paralysis_chance = 0
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = 1
	BattleStatuses.give_status(battle, own, &"paralysis")
	# 120 × 1.5 = 180, × 0.25 = 45: slower than 120.
	assert_int(BattleFormulas.stat_of(battle, own, &"speed")).is_equal(45)
	assert_array(_acted(battle, WgBattleChoice.use(0))).is_equal(["used.wild", "used"])
	own.ability = &"quick_feet"
	assert_array(_acted(battle, WgBattleChoice.use(0))).is_equal(["used", "used.wild"])


func test_a_speed_tie_is_drawn() -> void:
	var firsts := {}
	for seed in 30:
		var battle := _battle([_world.make(&"plainmon")], [_world.make(&"flamon")], seed)
		firsts[_acted(battle, WgBattleChoice.use(0))[0]] = true
	assert_array(firsts.keys()).contains_exactly_in_any_order(["used", "used.wild"])


func test_a_switch_comes_before_any_move() -> void:
	var battle := _battle(
		[_world.make(&"plainmon"), _world.make(&"aquamon")],
		[_world.make(&"flamon", [&"quick_attack"])]
	)
	battle.sides[1][0].stages[&"speed"] = 6
	assert_array(_acted(battle, WgBattleChoice.switch_to(1))).is_equal(
		["come_back.switch", "used.wild"]
	)
	# The foe's move reached the one sent out.
	assert_object(battle.active(0)).is_same(battle.sides[0][1])
	assert_int(battle.sides[0][1].hp).is_less(battle.sides[0][1].max_hp)
	assert_int(battle.sides[0][0].hp).is_equal(battle.sides[0][0].max_hp)


func test_a_switch_resets_the_stages_and_effects_of_the_one_called_back() -> void:
	var battle := _battle(
		[_world.make(&"plainmon"), _world.make(&"aquamon")], [_world.make(&"flamon", [&"growl"])]
	)
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"attack"] = 2
	BattleStatuses.give_status(battle, own, &"confusion")
	_acted(battle, WgBattleChoice.switch_to(1))
	assert_int(own.stages[&"attack"]).is_equal(0)
	assert_array(own.effects).is_empty()
	assert_int(own.position).is_equal(-1)


func test_a_switch_to_one_fainted_or_on_the_field_is_refused() -> void:
	var fainted := _world.make(&"aquamon")
	fainted.hp = 0
	var battle := _battle([_world.make(&"plainmon"), fainted], [_world.make(&"flamon")])
	battle.choose(WgBattleChoice.switch_to(1))
	assert_bool(battle.has_chosen()).is_false()
	battle.choose(WgBattleChoice.switch_to(0))
	assert_bool(battle.has_chosen()).is_false()
	assert_array(battle.play_turn()).is_empty()
	assert_int(battle.turn).is_equal(0)


func test_a_move_spends_a_pp_and_one_without_is_refused() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"tackle", &"growl"])], [_world.make(&"flamon")]
	)
	var own: WgBattler = battle.sides[0][0]
	_acted(battle, WgBattleChoice.use(0))
	assert_int(own.moves[0].pp).is_equal(9)
	own.moves[0].pp = 0
	assert_array(World.keys(battle.choose(WgBattleChoice.use(0)))).is_equal(["wg.battle.no_pp"])
	assert_bool(battle.has_chosen()).is_false()
	assert_array(World.keys(battle.choose(WgBattleChoice.use(1)))).is_empty()
	assert_bool(battle.has_chosen()).is_true()


func test_with_no_pp_left_it_struggles_and_is_hurt_by_a_quarter() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_world.make(&"flamon", [&"growl"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.moves[0].pp = 0
	own.stages[&"speed"] = 1
	battle.config.critical_rates.assign([0])
	battle.choose(WgBattleChoice.use(0))
	var events := battle.play_turn()
	var is_used := func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.used"
	var used: WgBattleEvent = events.filter(is_used)[0]
	assert_str(used.values["move"]).is_equal("wg.battle.struggle")
	assert_array(World.keys(events)).contains(["wg.battle.recoil"])
	# Typeless, 50 power: 22 × 50 = 1100, × 120 / 50 = 2640, / 120 = 22, + 2.
	assert_int(foe.max_hp - foe.hp).is_equal(24)
	@warning_ignore("integer_division")
	assert_int(own.max_hp - own.hp).is_equal(own.max_hp / 4)
	assert_int(own.moves[0].pp).is_equal(0)


func test_a_wild_foe_picks_among_its_moves_with_pp() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"growl"])], [_world.make(&"flamon", [&"tackle", &"growl"])]
	)
	var foe: WgBattler = battle.sides[1][0]
	foe.moves[1].pp = 0
	for _turn in 5:
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
	assert_int(foe.moves[0].pp).is_equal(5)
	assert_int(foe.moves[1].pp).is_equal(0)
