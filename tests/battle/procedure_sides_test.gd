extends GdUnitTestSuite

# Healing and the side (feature 33, step 5d): Recover and its kind, Heal
# Bell and its kind, Haze, Splash, a type added, Reflect and Light Screen,
# Brick Break, Mud Sport and Water Sport.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, no critical hit, the damage's random factor at 100,
## the player's Pokémon faster.
func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


## A plainmon knowing `moves` against one of level 50 knowing `foe_moves`
## (Growl: a move that works, said and kept off by nothing here).
func _plain(moves: Array, foe_moves: Array = [&"growl"]) -> WgBattle:
	return _battle([_world.make(&"plainmon", moves)], [_world.make(&"plainmon", foe_moves)])


## A turn: the player's move `slot` chosen.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The HP `battler` lost in `events` (a gain: negative).
static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			found.append(event.from - event.to)
	return found


## The damage of the move `id` from `user` on `target`, no critical hit
## unless `critical`.
func _damage(
	battle: WgBattle, user: WgBattler, target: WgBattler, id: StringName, critical := false
) -> int:
	return battle.damage(user, target, _world.moves.find(id), critical)


# --- Recover and its kind ---------------------------------------------------


func test_recover_gives_back_half_the_max_hp() -> void:
	var battle := _plain([&"recover"])
	var own: WgBattler = battle.sides[0][0]
	own.hp = 10
	var events := _turn(battle)
	@warning_ignore("integer_division")
	assert_array(_lost(events, own)).is_equal([-(own.max_hp / 2)])
	assert_array(World.keys(events)).contains(["wg.battle.hp_restored"])
	# One short of full: 1 HP.
	own.hp = own.max_hp - 1
	assert_array(_lost(_turn(battle), own)).is_equal([-1])


func test_recover_at_full_hp_says_so_and_fails_in_its_user_s_history() -> void:
	var battle := _plain([&"recover"])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_array(_lost(events, own)).is_empty()
	assert_array(World.keys(events)).contains(["wg.battle.hp_full"])
	assert_array(World.keys(events)).not_contains(["wg.battle.failed"])
	assert_bool(own.last_used()["success"]).is_false()
	own.hp -= 1
	_turn(battle)
	assert_bool(own.last_used()["success"]).is_true()


func test_heal_pulse_heals_its_target_the_foe_in_a_single_battle() -> void:
	var battle := _plain([&"heal_pulse"])
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 1
	var events := _turn(battle)
	@warning_ignore("integer_division")
	assert_array(_lost(events, foe)).is_equal([-(foe.max_hp / 2)])
	assert_array(World.keys(events)).contains(["wg.battle.hp_restored.wild"])


# --- Heal Bell and its kind -------------------------------------------------


func test_heal_bell_cures_the_whole_party_on_the_field_or_not_each_said() -> void:
	var battle := _battle(
		[
			_world.make(&"plainmon", [&"heal_bell"]),
			_world.make(&"plainmon", [&"tackle"]),
			_world.make(&"plainmon", [&"tackle"])
		],
		[_world.make(&"plainmon", [&"growl"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var benched: WgBattler = battle.sides[0][1]
	var fainted: WgBattler = battle.sides[0][2]
	own.status = &"burn"
	benched.status = &"sleep"
	fainted.hp = 0
	fainted.status = &"poison"
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.cured.burn", "wg.battle.woke_up"])
	assert_array(keys).not_contains(["wg.battle.cured.poison", "wg.battle.no_effect_at_all"])
	assert_array([own.status, benched.status, fainted.status]).is_equal([&"", &"", &"poison"])
	# Nobody to cure.
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.no_effect_at_all"])


func test_heal_bell_cures_the_foe_s_party_for_the_foe() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"growl"])], [_world.make(&"plainmon", [&"aromatherapy"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.status = &"paralysis"
	foe.status = &"paralysis"
	own.stages[&"speed"] = 0
	foe.stages[&"speed"] = 6
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.cured.paralysis.wild"])
	assert_str(String(own.status)).is_equal("paralysis")
	assert_str(String(foe.status)).is_empty()


func test_refresh_cures_its_user_s_poison_burn_or_paralysis_only() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"refresh"]), _world.make(&"plainmon", [&"tackle"])],
		[_world.make(&"plainmon", [&"growl"])]
	)
	var own: WgBattler = battle.sides[0][0]
	var benched: WgBattler = battle.sides[0][1]
	own.status = &"toxic"
	benched.status = &"burn"
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.cured.poison"])
	assert_str(String(own.status)).is_empty()
	assert_str(String(benched.status)).is_equal("burn")
	# Asleep or frozen: not for Refresh, as the main games.
	var refresh := _world.moves.find(&"refresh")
	var procedure := battle.procedures.procedure_for(refresh)
	var targets: Array[WgBattler] = [own]
	for status: StringName in [&"sleep", &"freeze"]:
		own.status = status
		battle.events.clear()
		procedure.deal_effect(battle, own, refresh, targets)
		assert_array(World.keys(battle.events)).is_equal(["wg.battle.no_effect_at_all"])
		assert_str(String(own.status)).is_equal(String(status))


# --- Haze, Clear Smog -------------------------------------------------------


func test_haze_takes_every_stage_away_its_user_s_first() -> void:
	var battle := _plain([&"haze"], [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"attack"] = 2
	foe.stages[&"evasion"] = -1
	var keys := World.keys(_turn(battle))
	var mine := keys.find("wg.battle.stats_reset")
	assert_int(mine).is_greater(-1)
	assert_int(keys.find("wg.battle.stats_reset.wild")).is_greater(mine)
	assert_bool(own.stages.values().all(func(stage: int) -> bool: return stage == 0)).is_true()
	assert_bool(foe.stages.values().all(func(stage: int) -> bool: return stage == 0)).is_true()


func test_haze_speaks_only_of_those_with_stages_and_fails_when_none_has_any() -> void:
	var battle := _plain([&"haze"], [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = 0
	battle.sides[1][0].stages[&"defense"] = 1
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.stats_reset.wild"])
	assert_array(keys).not_contains(["wg.battle.stats_reset"])
	keys = World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.failed"])
	assert_bool(own.last_used()["success"]).is_false()


func test_clear_smog_hits_then_takes_its_target_s_stages_never_failing() -> void:
	var battle := _plain([&"clear_smog"], [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.stages[&"attack"] = 1
	foe.stages[&"defense"] = 2
	var events := _turn(battle)
	assert_array(_lost(events, foe)).has_size(1)
	assert_array(World.keys(events)).contains(["wg.battle.stats_reset.wild"])
	assert_int(foe.stages[&"defense"]).is_equal(0)
	# Only its target's.
	assert_int(own.stages[&"attack"]).is_equal(1)
	events = _turn(battle)
	assert_array(_lost(events, foe)).has_size(1)
	assert_array(World.keys(events)).not_contains(["wg.battle.failed"])


# --- Splash -----------------------------------------------------------------


func test_splash_and_celebrate_do_nothing_and_say_so() -> void:
	for id: StringName in [&"splash", &"celebrate"]:
		var battle := _plain([id])
		var keys := World.keys(_turn(battle))
		assert_array(keys).contains(["wg.battle.used", "wg.battle.nothing"])
		assert_array(keys).not_contains(["wg.battle.failed"])


# --- A type added -----------------------------------------------------------


func test_trick_or_treat_adds_the_ghost_type_forest_s_curse_replaces_it() -> void:
	var battle := _plain([&"trick_or_treat", &"forest_s_curse"])
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_array(World.keys(events)).contains(["wg.battle.type_added.wild"])
	for event in events:
		if event.key == "wg.battle.type_added.wild":
			assert_dict(event.values).is_equal({"pokemon": foe.name(), "type": "ghost"})
	assert_array(foe.types).is_equal([&"normal", &"ghost"])
	assert_float(BattleFormulas.type_factor(battle, &"normal", foe)).is_equal(0.0)
	_turn(battle, 1)
	assert_array(foe.types).is_equal([&"normal", &"grass"])


func test_a_type_added_does_nothing_to_a_pokemon_of_that_type() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"trick_or_treat"])], [_world.make(&"spookmon", [&"growl"])]
	)
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.no_effect.wild"])
	assert_array(keys).not_contains(["wg.battle.type_added.wild"])
	assert_array((battle.sides[1][0] as WgBattler).types).is_equal([&"ghost"])


func test_a_type_added_goes_as_its_pokemon_leaves_the_field() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"growl"]), _world.make(&"plainmon", [&"growl"])],
		[_world.make(&"plainmon", [&"forest_s_curse"])]
	)
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = 0
	battle.sides[1][0].stages[&"speed"] = 6
	_turn(battle)
	assert_array(own.types).is_equal([&"normal", &"grass"])
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_array(own.types).is_equal([&"normal"])
	assert_str(String(own.added_type)).is_empty()


func test_a_type_added_goes_as_its_pokemon_faints() -> void:
	var battle := _plain([&"tackle"])
	var foe: WgBattler = battle.sides[1][0]
	foe.add_type(&"ghost")
	battle.hurt(foe, foe.hp)
	assert_array(foe.types).is_equal([&"normal"])


# --- Reflect, Light Screen --------------------------------------------------


func test_reflect_weakens_physical_moves_on_its_side_only_for_5_turns() -> void:
	var battle := _plain([&"reflect"], [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var before := _damage(battle, foe, own, &"tackle")
	var special := _damage(battle, foe, own, &"ember")
	var critical := _damage(battle, foe, own, &"tackle", true)
	var against_foe := _damage(battle, own, foe, &"tackle")
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.reflect"])
	var wall := BattleStatuses.side_effect(battle, 0, &"reflect")
	assert_int(wall.counter).is_equal(4)
	assert_int(_damage(battle, foe, own, &"tackle")).is_less(before)
	assert_int(_damage(battle, foe, own, &"ember")).is_equal(special)
	assert_int(_damage(battle, foe, own, &"tackle", true)).is_equal(critical)
	assert_int(_damage(battle, own, foe, &"tackle")).is_equal(against_foe)
	# An Infiltrator goes through.
	foe.ability = &"infiltrator"
	assert_int(_damage(battle, foe, own, &"tackle")).is_equal(before)
	foe.ability = &""
	# Raised already: it fails.
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	for _turn_left in 2:
		assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.reflect.ended"])
	# Its fifth turn, counting the one it was raised on.
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.reflect.ended"])
	assert_object(BattleStatuses.side_effect(battle, 0, &"reflect")).is_null()
	assert_int(_damage(battle, foe, own, &"tackle")).is_equal(before)


func test_light_screen_weakens_special_moves_8_turns_with_a_light_clay() -> void:
	var battle := _plain([&"light_screen"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.held_item = &"light_clay"
	var special := _damage(battle, foe, own, &"ember")
	var physical := _damage(battle, foe, own, &"tackle")
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.light_screen"])
	assert_int(BattleStatuses.side_effect(battle, 0, &"light_screen").counter).is_equal(7)
	assert_int(_damage(battle, foe, own, &"ember")).is_less(special)
	assert_int(_damage(battle, foe, own, &"tackle")).is_equal(physical)


func test_a_wall_s_damage_by_the_config_s_factor() -> void:
	var battle := _plain([&"tackle"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.config.wall_factor = 1.0
	var before := _damage(battle, foe, own, &"tackle")
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"reflect", 0, 5))
	assert_int(_damage(battle, foe, own, &"tackle")).is_equal(before)
	battle.config.wall_factor = 0.0
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"light_screen", 0, 5))
	BattleStatuses.side_effect(battle, 0, &"reflect").kill()
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"reflect", 0, 5))
	# × 0, then + 2: the formula's.
	assert_int(_damage(battle, foe, own, &"tackle")).is_less(before)


func test_the_foe_s_wall_has_the_foe_s_words() -> void:
	var battle := _plain([&"growl"], [&"reflect"])
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.reflect.foe"])
	for _turns in 4:
		keys = World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.reflect.ended.foe"])


func test_aurora_veil_fails_without_hail() -> void:
	var battle := _plain([&"aurora_veil"])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	assert_array(battle.side_effects[0]).is_empty()


# --- Brick Break ------------------------------------------------------------


func test_brick_break_breaks_the_walls_before_its_blow_each_end_said_once() -> void:
	var battle := _plain([&"brick_break"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var before := _damage(battle, own, foe, &"brick_break")
	BattleStatuses.add_side_effect(battle, 1, Wall.new(battle, &"reflect", 1, 5))
	BattleStatuses.add_side_effect(battle, 1, Wall.new(battle, &"light_screen", 1, 5))
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"reflect", 0, 5))
	var events := _turn(battle)
	var keys := World.keys(events)
	assert_int(keys.count("wg.battle.reflect.ended.foe")).is_equal(1)
	assert_int(keys.count("wg.battle.light_screen.ended.foe")).is_equal(1)
	assert_array(_lost(events, foe)).is_equal([before])
	var hp_at := events.find_custom(
		func(event: WgBattleEvent) -> bool: return event.kind == &"hp" and event.battler == foe
	)
	assert_int(keys.find("wg.battle.reflect.ended.foe")).is_less(hp_at)
	assert_array(battle.side_effects[1]).is_empty()
	# Its user's side keeps its own.
	assert_object(BattleStatuses.side_effect(battle, 0, &"reflect")).is_not_null()


func test_brick_break_kept_off_breaks_nothing() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"brick_break"])], [_world.make(&"spookmon", [&"growl"])]
	)
	BattleStatuses.add_side_effect(battle, 1, Wall.new(battle, &"reflect", 1, 5))
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.no_effect.wild"])
	assert_array(keys).not_contains(["wg.battle.reflect.ended.foe"])
	assert_object(BattleStatuses.side_effect(battle, 1, &"reflect")).is_not_null()


# --- Mud Sport, Water Sport -------------------------------------------------


func test_mud_sport_weakens_every_electric_move_for_5_turns() -> void:
	var battle := _plain([&"mud_sport"], [&"splash"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var shock := _damage(battle, own, foe, &"thunder_shock")
	var foe_shock := _damage(battle, foe, own, &"thunder_shock")
	var ember := _damage(battle, own, foe, &"ember")
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.mud_sport"])
	assert_int(_damage(battle, own, foe, &"thunder_shock")).is_less(shock)
	assert_int(_damage(battle, foe, own, &"thunder_shock")).is_less(foe_shock)
	assert_int(_damage(battle, own, foe, &"ember")).is_equal(ember)
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.failed"])
	for _turns in 2:
		assert_array(World.keys(_turn(battle))).not_contains(["wg.battle.mud_sport.ended"])
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.mud_sport.ended"])
	assert_array(battle.field_effects).is_empty()
	assert_int(_damage(battle, own, foe, &"thunder_shock")).is_equal(shock)


func test_water_sport_weakens_fire_by_the_config_s_factor() -> void:
	var battle := _plain([&"water_sport"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.config.sport_factor = 0.25
	battle.config.sport_turns = 2
	# Power 40 × 0.25: 10.
	var weakened := battle.damage(own, foe, _world.moves.find(&"ember"), false, 10)
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.water_sport"])
	assert_int(battle.field_effects[0].counter).is_equal(1)
	assert_int(_damage(battle, own, foe, &"ember")).is_equal(weakened)
	assert_array(World.keys(_turn(battle))).contains(["wg.battle.water_sport.ended"])


func test_the_field_s_effects_end_before_the_sides_as_the_reference_s() -> void:
	var battle := _plain([&"mud_sport"], [&"reflect"])
	var keys: Array[String] = []
	for _turns in 5:
		keys = World.keys(_turn(battle))
	var field := keys.find("wg.battle.mud_sport.ended")
	assert_int(field).is_greater(-1)
	assert_int(keys.find("wg.battle.reflect.ended.foe")).is_greater(field)


func test_the_config_s_side_numbers_are_checked() -> void:
	var own := WgBattleConfig.new()
	own.wall_turns = 0
	own.light_clay_turns = 0
	own.wall_factor = 1.5
	own.sport_turns = 0
	own.sport_factor = -0.5
	var config := WgBattleConfig.new()
	assert_int(config.take_from(own, WgBattleConfig.new()).size()).is_equal(5)
	assert_int(config.wall_turns).is_equal(5)
	assert_int(config.light_clay_turns).is_equal(8)
	assert_float(config.wall_factor).is_equal(0.5)
	assert_int(config.sport_turns).is_equal(5)
	assert_float(config.sport_factor).is_equal(0.5)
