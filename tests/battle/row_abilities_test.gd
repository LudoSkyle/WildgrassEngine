extends GdUnitTestSuite

# Design 41, batch 36: abilities that are a row on a built effect: White
# Smoke and Full Metal Body (Clear Body's), Big Pecks (Keen Eye's),
# Competitive (Defiant's), Tangling Hair (Gooey's), Cute Charm (Poison
# Point's), Magnet Pull (Shadow Tag's), Motor Drive and Lightning Rod
# (Sap Sipper's, Storm Drain drawing with Lightning Rod).

const World := preload("res://tests/support/battle_world.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Attract := preload("res://addons/wildgrass/battle/effects/attract.gd")
const CenterOfAttention := preload("res://addons/wildgrass/battle/effects/center_of_attention.gd")
const MALE := WgPokemon.Gender.MALE
const FEMALE := WgPokemon.Gender.FEMALE

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", species := &"plainmon", more := {}) -> WgPokemon:
	var made := more.duplicate()
	made["ability"] = ability
	return _world.make(species, [&"splash"], 50, made)


## A Pokémon of `gender` with `ability`.
func _gendered(gender: WgPokemon.Gender, ability := &"", more := {}) -> WgPokemon:
	var made := _mon(ability, &"plainmon", more)
	made.gender = gender
	return made


## A wild battle started.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.start()
	return battle


## The messages' keys, the banners ("ability clear_body") and the items'
## ("item destiny_knot").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"ability", &"item"]:
			found.append("%s %s" % [event.kind, event.what])
	return found


## What `hook` adds to the battle's events.
func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


## Sets `battle`'s draws so its next one in 100 is 29 (`hit`) or 30.
static func _draw(battle: WgBattle, hit: bool) -> void:
	for seed in 10000:
		var probe := RandomNumberGenerator.new()
		probe.seed = seed
		if probe.randi_range(0, 99) == (29 if hit else 30):
			battle.random.seed = seed
			return


## A Pokémon with `ability` knowing `known`.
func _knowing(ability: StringName, known: Array, species := &"plainmon") -> WgPokemon:
	return _world.make(species, known, 50, {"ability": ability})


## The events of a turn where the player uses its move of `slot`.
func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## A wild double started.
func _double(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


func test_white_smoke_keeps_its_stats_from_another_as_clear_body() -> void:
	var battle := _battle([_mon()], [_mon(&"white_smoke")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var lower := Statuses.change_stage.bind(battle, foe, &"attack", -1, own)
	assert_array(_told_by(battle, lower)).is_equal(
		["ability white_smoke", "wg.battle.stats_not_lowered.wild"]
	)
	assert_int(foe.stages[&"attack"]).is_equal(0)
	Statuses.change_stage(battle, foe, &"attack", -1, foe)
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	own.ability = &"mold_breaker"
	Statuses.change_stage(battle, foe, &"attack", -1, own)
	assert_int(foe.stages[&"attack"]).is_equal(-2)


func test_full_metal_body_keeps_its_stats_from_a_mold_breaker_too() -> void:
	var battle := _battle([_mon(&"mold_breaker")], [_mon(&"full_metal_body")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var lower := Statuses.change_stage.bind(battle, foe, &"defense", -1, own)
	assert_array(_told_by(battle, lower)).contains(
		["ability full_metal_body", "wg.battle.stats_not_lowered.wild"]
	)
	assert_int(foe.stages[&"defense"]).is_equal(0)
	Statuses.change_stage(battle, foe, &"defense", -1, foe)
	assert_int(foe.stages[&"defense"]).is_equal(-1)


func test_big_pecks_keeps_its_defense_from_another_s_drops() -> void:
	var battle := _battle([_mon()], [_mon(&"big_pecks")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var lower := Statuses.change_stage.bind(battle, foe, &"defense", -1, own)
	assert_array(_told_by(battle, lower)).is_equal(
		["ability big_pecks", "wg.battle.defense_not_lowered.wild"]
	)
	assert_int(foe.stages[&"defense"]).is_equal(0)
	Statuses.change_stage(battle, foe, &"attack", -1, own)
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	Statuses.change_stage(battle, foe, &"defense", -1)
	assert_int(foe.stages[&"defense"]).is_equal(-1)
	own.ability = &"mold_breaker"
	Statuses.change_stage(battle, foe, &"defense", -1, own)
	assert_int(foe.stages[&"defense"]).is_equal(-2)


func test_competitive_raises_the_special_attack_by_two_when_a_foe_lowers_a_stage() -> void:
	var battle := _battle([_mon()], [_mon(&"competitive")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var lower := Statuses.change_stage.bind(battle, foe, &"defense", -1, own)
	assert_array(_told_by(battle, lower)).is_equal(
		[
			"wg.battle.stat.defense.fell.wild",
			"ability competitive",
			"wg.battle.stat.special_attack.rose_sharply.wild"
		]
	)
	assert_int(foe.stages[&"special_attack"]).is_equal(2)
	assert_int(foe.stages[&"attack"]).is_equal(0)
	Statuses.change_stage(battle, foe, &"defense", -1, foe)
	assert_int(foe.stages[&"special_attack"]).is_equal(2)


func test_tangling_hair_slows_a_contact_move_s_user_as_gooey() -> void:
	var battle := _battle([_mon()], [_mon(&"tangling_hair")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var hair := BattleField.ability_of(battle, foe)
	var scratch := battle.moves.find(&"scratch")
	assert_array(_told_by(battle, hair.on_post_damage.bind(battle, foe, 1, own, scratch))).is_equal(
		["ability tangling_hair", "wg.battle.stat.speed.fell"]
	)
	assert_int(own.stages[&"speed"]).is_equal(-1)
	var tackle := battle.moves.find(&"tackle")
	assert_array(_told_by(battle, hair.on_post_damage.bind(battle, foe, 1, own, tackle))).is_empty()


func test_gooey_says_nothing_when_its_user_s_speed_can_t_fall() -> void:
	for ability: StringName in [&"gooey", &"tangling_hair"]:
		var battle := _battle([_mon(&"clear_body")], [_mon(ability)])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var hook := BattleField.ability_of(battle, foe).on_post_damage.bind(
			battle, foe, 1, own, battle.moves.find(&"scratch")
		)
		assert_array(_told_by(battle, hook)).override_failure_message(ability).is_empty()
		assert_int(own.stages[&"speed"]).is_equal(0)


func test_cute_charm_makes_a_contact_move_s_user_fall_in_love_three_times_in_ten() -> void:
	var battle := _battle([_gendered(MALE, &"oblivious")], [_gendered(FEMALE, &"cute_charm")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var charm := BattleField.ability_of(battle, foe)
	var hook := charm.on_post_damage.bind(battle, foe, 1, own, battle.moves.find(&"scratch"))
	_draw(battle, false)
	assert_array(_told_by(battle, hook)).is_empty()
	_draw(battle, true)
	assert_array(_told_by(battle, hook)).is_equal(["ability cute_charm", "wg.battle.attract.fell"])
	assert_object(own.effect(&"attract").get(&"loved")).is_same(foe)
	assert_object(foe.effect(&"attract")).is_null()
	_draw(battle, true)
	assert_array(_told_by(battle, hook)).is_empty()


func test_cute_charm_draws_before_it_tests_the_genders() -> void:
	var battle := _battle([_gendered(FEMALE)], [_gendered(FEMALE, &"cute_charm")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var charm := BattleField.ability_of(battle, foe)
	var scratch := battle.moves.find(&"scratch")
	_draw(battle, true)
	var state := battle.random.state
	(
		assert_array(_told_by(battle, charm.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_empty()
	)
	assert_int(battle.random.state).is_not_equal(state)
	# Nothing drawn for a move without contact, another's, or a fainted user.
	own.pokemon.gender = MALE
	state = battle.random.state
	charm.on_post_damage(battle, foe, 1, own, battle.moves.find(&"tackle"))
	charm.on_post_damage(battle, own, 1, foe, scratch)
	charm.on_post_damage(battle, foe, 1, foe, scratch)
	own.hp = 0
	charm.on_post_damage(battle, foe, 1, own, scratch)
	assert_int(battle.random.state).is_equal(state)
	assert_object(own.effect(&"attract")).is_null()


func test_cute_charm_s_love_goes_back_through_a_destiny_knot() -> void:
	var battle := _battle(
		[_gendered(MALE, &"", {"held_item": &"destiny_knot"})], [_gendered(FEMALE, &"cute_charm")]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var charm := BattleField.ability_of(battle, foe)
	_draw(battle, true)
	var hook := charm.on_post_damage.bind(battle, foe, 1, own, battle.moves.find(&"scratch"))
	assert_array(_told_by(battle, hook)).is_equal(
		[
			"ability cute_charm",
			"wg.battle.attract.fell",
			"item destiny_knot",
			"wg.battle.attract.fell.wild"
		]
	)
	assert_object(foe.effect(&"attract").get(&"loved")).is_same(own)


func test_magnet_pull_keeps_a_steel_foe_from_switching_out_or_running_away() -> void:
	var battle := _battle([_mon(&"", &"ironmon"), _mon()], [_mon(&"magnet_pull")])
	var foe: WgBattler = battle.sides[1][0]
	var events := battle.choose(WgBattleChoice.switch_to(1))
	assert_array(_told(events)).is_equal(["ability magnet_pull", "wg.battle.shadow_tag.wild"])
	assert_str(events[1].values["pokemon"]).is_equal(foe.name())
	assert_str(events[1].values["ability"]).is_equal(
		BattleAbilities.ability_name(battle, &"magnet_pull")
	)
	assert_array(_told(battle.choose(WgBattleChoice.run()))).is_equal(
		["ability magnet_pull", "wg.battle.cant_escape"]
	)
	assert_bool(battle.is_over()).is_false()


func test_magnet_pull_holds_a_steel_holder_too_but_lets_another_go() -> void:
	var steel := _battle([_mon(&"magnet_pull", &"ironmon")], [_mon(&"magnet_pull")])
	assert_array(_told(steel.choose(WgBattleChoice.run()))).is_equal(
		["ability magnet_pull", "wg.battle.cant_escape"]
	)
	var plain := _battle([_mon()], [_mon(&"magnet_pull")])
	assert_array(_told(plain.choose(WgBattleChoice.run()))).not_contains(
		["ability magnet_pull", "wg.battle.cant_escape"]
	)


func test_a_destiny_knot_sends_nothing_back_to_a_holder_in_love_already() -> void:
	var battle := _double(
		[_gendered(MALE, &"", {"held_item": &"destiny_knot"}), _gendered(MALE)],
		[_gendered(FEMALE, &"cute_charm"), _mon()]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var other: WgBattler = battle.sides[0][1]
	var charm := BattleField.ability_of(battle, foe)
	foe.add_effect(Attract.new(other))
	_draw(battle, true)
	var hook := charm.on_post_damage.bind(battle, foe, 1, own, battle.moves.find(&"scratch"))
	assert_array(_told_by(battle, hook)).is_equal(["ability cute_charm", "wg.battle.attract.fell"])
	assert_object(foe.effect(&"attract").get(&"loved")).is_same(other)


func test_motor_drive_takes_electric_moves_thunder_wave_too_for_speed() -> void:
	var battle := _battle(
		[_knowing(&"", [&"thunder_wave", &"thunder_shock"])], [_mon(&"motor_drive")]
	)
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_array(told).contains(["ability motor_drive", "wg.battle.stat.speed.rose.wild"])
	assert_str(foe.status).is_empty()
	assert_int(foe.stages[&"speed"]).is_equal(1)
	_turn(battle, 1)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(foe.stages[&"speed"]).is_equal(2)


func test_lightning_rod_takes_electric_moves_aimed_at_it_thunder_wave_too() -> void:
	var battle := _battle([_knowing(&"", [&"thunder_wave"])], [_mon(&"lightning_rod")])
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	assert_array(told).contains(
		["ability lightning_rod", "wg.battle.stat.special_attack.rose.wild"]
	)
	assert_str(foe.status).is_empty()
	assert_int(foe.stages[&"special_attack"]).is_equal(1)


func test_lightning_rod_draws_a_single_target_move_aimed_at_its_ally() -> void:
	var battle := _double(
		[_knowing(&"", [&"thunder_shock"]), _knowing(&"", [&"splash"])],
		[_mon(&"lightning_rod"), _mon()]
	)
	var rod: WgBattler = battle.sides[1][0]
	var ally: WgBattler = battle.sides[1][1]
	battle.choose(WgBattleChoice.use(0, 1, 1))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(ally.hp).is_equal(ally.max_hp)
	assert_int(rod.hp).is_equal(rod.max_hp)
	assert_int(rod.stages[&"special_attack"]).is_equal(1)


func test_lightning_rod_takes_its_own_ally_s_move_aimed_at_a_foe() -> void:
	var battle := _double(
		[_knowing(&"lightning_rod", [&"splash"]), _knowing(&"", [&"thunder_shock"])],
		[_mon(), _mon()]
	)
	var rod: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.play_turn()
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(rod.stages[&"special_attack"]).is_equal(1)


func test_lightning_rod_draws_no_spread_move_nor_any_under_follow_me() -> void:
	var battle := _double([_mon(), _mon()], [_mon(&"lightning_rod"), _mon(&"storm_drain")])
	var own: WgBattler = battle.sides[0][0]
	var rod: WgBattler = battle.sides[1][0]
	var drain: WgBattler = battle.sides[1][1]
	var shock := battle.moves.find(&"thunder_shock")
	var spread := shock.duplicate() as WgMove
	spread.target = &"adjacent_all_foe"
	var hook := BattleField.ability_of(battle, rod).on_move_prevention_target
	assert_bool(hook.call(battle, own, drain, spread)).is_false()
	assert_bool(hook.call(battle, own, rod, spread)).is_true()
	assert_bool(hook.call(battle, rod, drain, shock)).is_false()
	assert_bool(hook.call(battle, own, drain, battle.moves.find(&"water_gun"))).is_false()
	var water := BattleField.ability_of(battle, drain).on_move_prevention_target
	assert_bool(water.call(battle, own, rod, battle.moves.find(&"water_gun"))).is_true()
	own.ability = &"mold_breaker"
	assert_bool(hook.call(battle, own, drain, shock)).is_false()
	own.ability = &""
	var follower: WgBattler = battle.sides[0][1]
	follower.add_effect(CenterOfAttention.new(battle.moves.find(&"follow_me")))
	assert_bool(hook.call(battle, own, rod, shock)).is_false()
	assert_bool(hook.call(battle, own, drain, shock)).is_false()


func test_sap_sipper_and_motor_drive_draw_nothing_aimed_at_another() -> void:
	var battle := _double([_mon(), _mon()], [_mon(&"motor_drive"), _mon(&"sap_sipper")])
	var own: WgBattler = battle.sides[0][0]
	var motor: WgBattler = battle.sides[1][0]
	var sipper: WgBattler = battle.sides[1][1]
	var shock := battle.moves.find(&"thunder_shock")
	var hook := BattleField.ability_of(battle, motor).on_move_prevention_target
	assert_bool(hook.call(battle, own, sipper, shock)).is_false()
	assert_bool(hook.call(battle, own, motor, shock)).is_true()
	var vine := battle.moves.find(&"vine_whip")
	var sip := BattleField.ability_of(battle, sipper).on_move_prevention_target
	assert_bool(sip.call(battle, own, motor, vine)).is_false()
	assert_bool(BattleField.ability_of(battle, motor).reaches_allies()).is_false()
