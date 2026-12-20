extends GdUnitTestSuite

# The pinch berries and the berries of a blow (held items, batch 2):
# Liechi, Ganlon, Salac, Petaya, Apicot, Starf, Lansat and Micle Berry
# (`pinch_berry.gd`), Custap Berry, Jaboca and Rowap Berry, Kee and
# Maranga Berry.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")

## Each stat berry and its stat.
const STATS: Dictionary[StringName, StringName] = {
	&"liechi_berry": &"attack",
	&"ganlon_berry": &"defense",
	&"salac_berry": &"speed",
	&"petaya_berry": &"special_attack",
	&"apicot_berry": &"special_defense",
}
## The berries with no use of their own, as Studio's kind `Item`.
const BARE: Array[StringName] = [
	&"starf_berry",
	&"lansat_berry",
	&"custap_berry",
	&"jaboca_berry",
	&"rowap_berry",
	&"kee_berry",
	&"maranga_berry",
]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in STATS:
		_item(id, &"stat_boost", {"berry": {}, "stat": STATS[id], "count": 1})
	_item(&"micle_berry", &"stat_boost", {"berry": {}, "stat": &"accuracy", "count": 1})
	for id in BARE:
		_item(id, &"", {"berry": {}})


func after_test() -> void:
	_world.cleanup()


func _item(id: StringName, kind: StringName, data: Dictionary) -> void:
	var item := WgItem.new()
	item.id = id
	item.kind = kind
	item.name = String(id).capitalize()
	item.data = data
	_world.items.register(item)


## A wild battle: the player's Pokémon holding `berry` (`ability`,
## knowing `moves`, level 50), the foe (`foe_ability`, knowing
## `foe_moves`, level 100, faster); started, nothing said yet.
func _battle(
	berry: StringName,
	ability := &"",
	moves: Array = [&"splash"],
	foe_moves: Array = [&"splash"],
	foe_ability := &""
) -> WgBattle:
	var own := _world.make(&"plainmon", moves, 50, {"held_item": berry, "ability": ability})
	var foe := _world.make(&"plainmon", foe_moves, 100, {"ability": foe_ability})
	var battle := _world.battle([own], [foe], 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _turn(battle: WgBattle, move := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(move)))
	events.append_array(battle.play_turn())
	return events


## `battler` at `rate` of its max HP.
func _low(battler: WgBattler, rate := 0.25) -> void:
	battler.hp = int(battler.max_hp * rate)


# --- Liechi, Ganlon, Salac, Petaya, Apicot ----------------------------------------------


func test_each_stat_berry_raises_its_stat_once_at_a_quarter_at_a_turn_s_end() -> void:
	for berry: StringName in STATS:
		var battle := _battle(berry)
		var own := _own(battle)
		_low(own)
		var told := World.keys(_turn(battle))
		assert_int(own.stages[STATS[berry]]).override_failure_message(berry).is_equal(1)
		assert_str(own.held_item).is_empty()
		assert_str(own.kept_item).is_empty()
		assert_bool(own.ate_berry).is_true()
		assert_array(told).contains([WgBattle.STAT_KEY + "%s.rose" % STATS[berry]])


func test_it_is_kept_above_a_quarter_eaten_at_half_with_gluttony() -> void:
	var battle := _battle(&"liechi_berry")
	_own(battle).hp = int(_own(battle).max_hp * 0.25) + 1
	_turn(battle)
	assert_str(_own(battle).held_item).is_equal("liechi_berry")
	_own(battle).max_hp = 200
	_own(battle).hp = 50
	_turn(battle)
	assert_str(_own(battle).held_item).is_empty()
	battle = _battle(&"liechi_berry", &"gluttony")
	_low(_own(battle), 0.5)
	_turn(battle)
	assert_str(_own(battle).held_item).is_empty()
	assert_int(_own(battle).stages[&"attack"]).is_equal(1)


func test_a_blow_leaving_its_holder_low_makes_it_eat_at_once() -> void:
	var battle := _battle(&"salac_berry", &"", [&"splash"], [&"super_fang"])
	var own := _own(battle)
	_low(own, 0.49)
	var told := World.keys(_turn(battle))
	assert_int(own.stages[&"speed"]).is_equal(1)
	assert_int(told.find(WgBattle.STAT_KEY + "speed.rose")).is_less(told.rfind("wg.battle.used"))


func test_pluck_s_blow_leaves_it_for_pluck_and_another_s_blow_for_its_holder() -> void:
	var battle := _battle(&"liechi_berry")
	var own := _own(battle)
	_low(own)
	var berry := BattleField.item_of(battle, own)
	berry.on_post_damage(battle, own, 1, _foe(battle), _world.moves.find(&"pluck"))
	berry.on_post_damage(battle, _foe(battle), 1, own, _world.moves.find(&"tackle"))
	assert_str(own.held_item).is_equal("liechi_berry")
	berry.on_post_damage(battle, own, 1, _foe(battle), _world.moves.find(&"tackle"))
	assert_int(own.stages[&"attack"]).is_equal(1)


func test_ripen_doubles_it_and_a_foe_with_unnerve_keeps_it() -> void:
	var battle := _battle(&"petaya_berry", &"ripen")
	_low(_own(battle))
	_turn(battle)
	assert_int(_own(battle).stages[&"special_attack"]).is_equal(2)
	for ability: StringName in [&"unnerve", &"as_one"]:
		battle = _battle(&"petaya_berry", &"", [&"splash"], [&"splash"], ability)
		_low(_own(battle))
		_turn(battle)
		assert_str(_own(battle).held_item).is_equal("petaya_berry")


func test_starf_berry_raises_one_stat_of_seven_a_stage_as_the_reference() -> void:
	var seen := {}
	for seed in 12:
		var battle := _battle(&"starf_berry")
		battle.seed_all(seed)
		_low(_own(battle))
		_turn(battle)
		var raised: Array[StringName] = []
		for stat: StringName in WgBattler.STAGED:
			if _own(battle).stages[stat] != 0:
				raised.append(stat)
				assert_int(_own(battle).stages[stat]).is_equal(1)
		assert_int(raised.size()).is_equal(1)
		seen[raised[0]] = true
	assert_int(seen.size()).is_greater(2)


# --- Lansat Berry -----------------------------------------------------------------------


func test_lansat_berry_pumps_its_holder_once_focus_energy_added() -> void:
	var battle := _battle(&"lansat_berry")
	var own := _own(battle)
	own.add_effect(FocusEnergy.new(battle, own))
	_low(own)
	var told := World.keys(_turn(battle))
	assert_array(told).contains(["wg.battle.pumped"])
	assert_str(own.held_item).is_empty()
	var stage := 0
	for effect in battle.each_effects([own]):
		stage += effect.critical_count_modifier(own, _foe(battle), null)
	assert_int(stage).is_equal(4)
	own.held_item = &"lansat_berry"
	_turn(battle)
	assert_str(own.held_item).is_equal("lansat_berry")


# --- Micle Berry ------------------------------------------------------------------------


func test_micle_berry_makes_its_holder_s_next_move_surer_then_ends() -> void:
	var battle := _battle(&"micle_berry", &"", [&"splash", &"tackle"])
	var own := _own(battle)
	_low(own)
	var told := World.keys(_turn(battle))
	assert_array(told).contains(["wg.battle.micle_berry"])
	assert_str(own.held_item).is_empty()
	var aim := own.effect(&"micle_berry")
	assert_object(aim).is_not_null()
	assert_float(aim.chance_of_hit_multiplier(own, _foe(battle), null)).is_equal(1.2)
	assert_float(aim.chance_of_hit_multiplier(_foe(battle), own, null)).is_equal(1.0)
	_turn(battle, 1)
	assert_object(own.effect(&"micle_berry")).is_null()


func test_micle_berry_eaten_from_a_blow_lasts_past_the_foe_s_action() -> void:
	var battle := _battle(&"micle_berry", &"", [&"splash"], [&"super_fang"])
	var own := _own(battle)
	own.history.append({"move": &"splash"})
	_low(own)
	BattleField.item_of(battle, own).on_post_damage(
		battle, own, 1, _foe(battle), _world.moves.find(&"super_fang")
	)
	for effect in battle.each_effects([own, _foe(battle)]):
		effect.on_post_action_event(battle)
	assert_object(own.effect(&"micle_berry")).is_not_null()
	own.history.append({"move": &"splash"})
	for effect in battle.each_effects([own, _foe(battle)]):
		effect.on_post_action_event(battle)
	assert_object(own.effect(&"micle_berry")).is_null()


# --- Custap Berry -----------------------------------------------------------------------


func test_custap_berry_lets_a_low_holder_move_first_used_up_its_words_before_its_action() -> void:
	var battle := _battle(&"custap_berry", &"", [&"tackle"], [&"tackle"])
	var own := _own(battle)
	_low(own)
	var told := World.keys(_turn(battle))
	assert_str(own.held_item).is_empty()
	assert_bool(own.ate_berry).is_true()
	var words := told.find("wg.battle.quick_claw")
	assert_int(words).is_greater_equal(0)
	assert_str(told[words + 1]).is_equal("wg.battle.used")
	assert_int(told.find("wg.battle.used")).is_equal(words + 1)


func test_custap_berry_waits_above_a_quarter_and_under_unnerve() -> void:
	var battle := _battle(&"custap_berry", &"", [&"tackle"], [&"tackle"])
	var told := World.keys(_turn(battle))
	assert_str(_own(battle).held_item).is_equal("custap_berry")
	assert_int(told.find("wg.battle.quick_claw")).is_equal(-1)
	battle = _battle(&"custap_berry", &"", [&"tackle"], [&"tackle"], &"unnerve")
	_low(_own(battle))
	_turn(battle)
	assert_str(_own(battle).held_item).is_equal("custap_berry")


# --- Jaboca and Rowap Berry -------------------------------------------------------------


func test_jaboca_berry_hurts_the_user_of_a_physical_blow_by_an_eighth() -> void:
	var battle := _battle(&"jaboca_berry", &"", [&"splash"], [&"tackle"])
	var foe := _foe(battle)
	var told := World.keys(_turn(battle))
	assert_str(_own(battle).held_item).is_empty()
	@warning_ignore("integer_division")
	assert_int(foe.hp).is_equal(foe.max_hp - foe.max_hp / 8)
	assert_array(told).contains(["wg.battle.is_hurt.wild"])


func test_rowap_berry_answers_a_special_blow_the_wrong_one_eats_it_for_nothing() -> void:
	var battle := _battle(&"rowap_berry", &"", [&"splash"], [&"water_gun"])
	_turn(battle)
	assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
	battle = _battle(&"jaboca_berry", &"", [&"splash"], [&"water_gun"])
	_turn(battle)
	assert_str(_own(battle).held_item).is_empty()
	assert_int(_foe(battle).hp).is_equal(_foe(battle).max_hp)


func test_a_user_with_magic_guard_is_not_hurt_by_jaboca_berry() -> void:
	var battle := _battle(&"jaboca_berry", &"", [&"splash"], [&"tackle"], &"magic_guard")
	_turn(battle)
	assert_str(_own(battle).held_item).is_empty()
	assert_int(_foe(battle).hp).is_equal(_foe(battle).max_hp)


# --- Kee and Maranga Berry --------------------------------------------------------------


func test_kee_berry_raises_defense_after_a_physical_blow_twice_with_ripen() -> void:
	var battle := _battle(&"kee_berry", &"", [&"splash"], [&"tackle"])
	_turn(battle)
	assert_int(_own(battle).stages[&"defense"]).is_equal(1)
	assert_str(_own(battle).held_item).is_empty()
	battle = _battle(&"maranga_berry", &"ripen", [&"splash"], [&"water_gun"])
	_turn(battle)
	assert_int(_own(battle).stages[&"special_defense"]).is_equal(2)


func test_kee_berry_is_eaten_for_nothing_by_a_special_blow_kept_under_sheer_force() -> void:
	var battle := _battle(&"kee_berry", &"", [&"splash"], [&"water_gun"])
	_turn(battle)
	assert_str(_own(battle).held_item).is_empty()
	assert_int(_own(battle).stages[&"defense"]).is_equal(0)
	battle = _battle(&"maranga_berry", &"", [&"splash"], [&"ember"], &"sheer_force")
	_turn(battle)
	assert_str(_own(battle).held_item).is_equal("maranga_berry")
	battle = _battle(&"maranga_berry", &"", [&"splash"], [&"water_gun"], &"sheer_force")
	_turn(battle)
	assert_int(_own(battle).stages[&"special_defense"]).is_equal(1)


# --- Eaten another way ------------------------------------------------------------------


func test_eaten_by_force_a_stat_berry_acts_whatever_the_hp_the_others_do_nothing() -> void:
	var battle := _battle(&"")
	var eater := _foe(battle)
	Items.eat(battle, eater, _world.items.find(&"liechi_berry"))
	assert_int(eater.stages[&"attack"]).is_equal(1)
	assert_bool(eater.ate_berry).is_true()
	Items.eat(battle, eater, _world.items.find(&"micle_berry"))
	assert_object(eater.effect(&"micle_berry")).is_not_null()
	assert_int(eater.stages[&"accuracy"]).is_equal(0)
	for berry: StringName in [&"custap_berry", &"jaboca_berry", &"kee_berry"]:
		battle = _battle(&"")
		eater = _foe(battle)
		Items.eat(battle, eater, _world.items.find(berry))
		assert_bool(eater.ate_berry).override_failure_message(berry).is_true()
		assert_int(eater.stages[&"defense"]).is_equal(0)
		assert_int(_own(battle).hp).is_equal(_own(battle).max_hp)


func test_plucked_its_eater_holding_the_same_berry_loses_it() -> void:
	var battle := _battle(&"")
	var eater := _foe(battle)
	eater.held_item = &"ganlon_berry"
	Items.eat(battle, eater, _world.items.find(&"ganlon_berry"))
	assert_str(eater.held_item).is_empty()
	assert_int(eater.stages[&"defense"]).is_equal(1)


func test_harvest_eats_a_pinch_berry_once_low_the_berries_of_a_blow_wait() -> void:
	var battle := _battle(&"apicot_berry")
	var own := _own(battle)
	BattleField.item_of(battle, own).harvested(battle)
	assert_str(own.held_item).is_equal("apicot_berry")
	_low(own)
	BattleField.item_of(battle, own).harvested(battle)
	assert_int(own.stages[&"special_defense"]).is_equal(1)
	for berry: StringName in [&"jaboca_berry", &"kee_berry", &"custap_berry"]:
		own.held_item = berry
		BattleField.item_of(battle, own).harvested(battle)
		assert_str(own.held_item).is_equal(berry)
