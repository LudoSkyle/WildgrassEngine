extends GdUnitTestSuite

# The effects that wait for a double battle (feature 33, step 8): Follow Me
# and Rage Powder, Helping Hand, Heal Pulse on an ally, the walls, an
# added effect on its user drawn once for all its targets.

const World := preload("res://tests/support/battle_world.gd")
const BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const CenterOfAttention := preload("res://addons/wildgrass/battle/effects/center_of_attention.gd")
const HelpingHand := preload("res://addons/wildgrass/battle/effects/helping_hand.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const SelfStat := preload("res://addons/wildgrass/battle/procedures/self_stat.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var special := WgMove.Category.SPECIAL
	var own := {"target": &"user", "priority": 2, "effect": &"follow_me"}
	_add(&"rage_powder", &"bug", status, 0, own.merged({"flags": [&"powder"]}))
	_add(
		&"helping_hand",
		&"normal",
		status,
		0,
		{"target": &"adjacent_ally", "priority": 5, "effect": &"helping_hand"}
	)
	_add(&"snipe_shot", &"water", special, 80)
	_add(&"swarm", &"bug", WgMove.Category.PHYSICAL, 40, {"target": &"random_foe"})
	var burning := [{"status": &"burn", "chance": 100}]
	var spread := {"target": &"adjacent_all_foe", "effect_chance": 50, "statuses": burning}
	_add(&"heat_wave", &"fire", special, 40, spread)
	var raising := [{"stat": &"attack", "stages": 1}]
	spread = {"target": &"adjacent_all_foe", "effect_chance": 50, "stat_changes": raising}
	_add(&"loud_swing", &"normal", WgMove.Category.PHYSICAL, 40, spread)
	spread = spread.merged({"effect_chance": 100}, true)
	_add(&"sure_swing", &"normal", WgMove.Category.PHYSICAL, 40, spread)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _add(
	id: StringName, type: StringName, category: WgMove.Category, power: int, more := {}
) -> void:
	var move := WgMove.new()
	move.id = id
	move.name = String(id).capitalize()
	move.type = type
	move.category = category
	move.power = power
	move.accuracy = 0
	move.pp = 10
	for key: String in more:
		if move.get(key) is Array:
			(move.get(key) as Array).assign(more[key])
		else:
			move.set(key, more[key])
	_world.moves.register(move)


## A wild double: `own` against `foe`, each a list of species knowing
## `own_known` and `foe_known`.
func _double(
	own: Array, own_known: Array, foe: Array, foe_known: Array = [&"splash"], seed := 1
) -> WgBattle:
	var battle := _world.battle(_made(own, own_known), _made(foe, foe_known), seed)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	return battle


func _made(species: Array, known: Array) -> Array:
	var made := []
	for id: StringName in species:
		made.append(_world.make(id, known))
	return made


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


## Whom `user`'s `id`, aimed at `position` of `side`, reaches: their species.
func _reached(battle: WgBattle, user: WgBattler, id: StringName, side: int, position: int) -> Array:
	var found := []
	for target in BattleTargets.targets(battle, user, _move(id), side, position):
		found.append(String(target.pokemon.species))
	return found


## The values of the message of `key` in `events`; {} if none.
static func _said(events: Array[WgBattleEvent], key: String) -> Dictionary:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event.values
	return {}


## The HP each battler of `events` lost, by its species.
static func _lost(events: Array[WgBattleEvent]) -> Dictionary:
	var lost := {}
	for event in events:
		if event.kind == &"hp" and event.to < event.from:
			var id := event.battler.pokemon.species
			lost[id] = int(lost.get(id, 0)) + event.from - event.to
	return lost


# --- Follow Me and Rage Powder ----------------------------------------------


func test_follow_me_draws_the_foes_moves_to_its_user() -> void:
	var battle := _double(
		[&"aquamon", &"leafmon"], [&"follow_me", &"splash"], [&"plainmon", &"plainmon"], [&"tackle"]
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(1))
	var events := battle.play_turn()
	assert_dict(_said(events, "wg.battle.center_of_attention")).is_equal({"pokemon": "Aquamon"})
	var lost := _lost(events)
	assert_bool(lost.has(&"aquamon")).is_true()
	assert_bool(lost.has(&"leafmon")).is_false()


func test_follow_me_keeps_the_base_tests_of_a_move() -> void:
	var battle := _double(
		[&"aquamon", &"leafmon"], [&"follow_me", &"splash"], [&"plainmon", &"plainmon"], [&"tackle"]
	)
	battle.config.one_species_moves.assign({"follow_me": "plainmon"})
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(1))
	var keys := World.keys(battle.play_turn())
	assert_bool(keys.has("wg.battle.failed")).is_true()
	assert_bool(keys.has("wg.battle.center_of_attention")).is_false()


func test_the_center_of_attention_draws_a_move_on_one_foe_of_its_side_only() -> void:
	var battle := _double(
		[&"aquamon", &"leafmon"], [&"tackle"], [&"plainmon", &"flamon"], [&"tackle"]
	)
	battle.start()
	var follower := battle.active(0, 0)
	var foe := battle.active(1, 0)
	follower.add_effect(CenterOfAttention.new(_move(&"follow_me")))
	assert_array(_reached(battle, foe, &"tackle", 0, 1)).is_equal(["aquamon"])
	assert_array(_reached(battle, foe, &"swarm", 0, 1)).is_equal(["aquamon"])
	# A move on its own side, or on every foe, is not drawn.
	assert_array(_reached(battle, foe, &"tackle", 1, 1)).is_equal(["flamon"])
	assert_array(_reached(battle, foe, &"heat_wave", 0, 1)).is_equal(["aquamon", "leafmon"])
	# Nor one of the follower's side.
	assert_array(_reached(battle, battle.active(0, 1), &"tackle", 1, 1)).is_equal(["flamon"])


func test_snipe_shot_a_two_turn_move_and_a_stalwart_s_move_are_not_drawn() -> void:
	var battle := _double(
		[&"aquamon", &"leafmon"], [&"tackle"], [&"plainmon", &"flamon"], [&"tackle"]
	)
	battle.start()
	var foe := battle.active(1, 0)
	battle.active(0, 0).add_effect(CenterOfAttention.new(_move(&"follow_me")))
	assert_array(_reached(battle, foe, &"snipe_shot", 0, 1)).is_equal(["leafmon"])
	assert_array(_reached(battle, foe, &"fly", 0, 1)).is_equal(["leafmon"])
	assert_array(_reached(battle, foe, &"solar_beam", 0, 1)).is_equal(["leafmon"])
	for steady: StringName in [&"stalwart", &"propeller_tail"]:
		foe.ability = steady
		assert_array(_reached(battle, foe, &"tackle", 0, 1)).is_equal(["leafmon"])


func test_rage_powder_draws_no_grass_type_overcoat_or_safety_goggles_move() -> void:
	var battle := _double(
		[&"aquamon", &"plainmon"], [&"tackle"], [&"plainmon", &"leafmon"], [&"tackle"]
	)
	battle.start()
	battle.active(0, 0).add_effect(CenterOfAttention.new(_move(&"rage_powder")))
	var foe := battle.active(1, 0)
	assert_array(_reached(battle, foe, &"tackle", 0, 1)).is_equal(["aquamon"])
	assert_array(_reached(battle, battle.active(1, 1), &"tackle", 0, 1)).is_equal(["plainmon"])
	foe.ability = &"overcoat"
	assert_array(_reached(battle, foe, &"tackle", 0, 1)).is_equal(["plainmon"])
	foe.ability = &""
	foe.held_item = &"safety_goggles"
	assert_array(_reached(battle, foe, &"tackle", 0, 1)).is_equal(["plainmon"])
	# Follow Me draws them all.
	battle.active(0, 0).effect(&"center_of_attention").kill()
	battle.active(0, 0).add_effect(CenterOfAttention.new(_move(&"follow_me")))
	assert_array(_reached(battle, battle.active(1, 1), &"tackle", 0, 1)).is_equal(["aquamon"])


func test_follow_me_fails_when_its_user_acts_last_or_its_ally_did_it() -> void:
	var battle := _double(
		[&"aquamon", &"leafmon"], [&"follow_me"], [&"plainmon", &"flamon"], [&"splash"]
	)
	battle.start()
	var first := battle.active(0, 0)
	var second := battle.active(0, 1)
	first.attack_order = 3
	second.attack_order = 0
	battle.active(1, 0).attack_order = 1
	battle.use_move(first, _move(&"follow_me"), -1, 0, 0)
	assert_array(World.keys(battle.events)).contains(["wg.battle.failed"])
	assert_object(first.effect(&"center_of_attention")).is_null()
	battle.use_move(second, _move(&"follow_me"), -1, 0, 1)
	assert_object(second.effect(&"center_of_attention")).is_not_null()
	battle.active(1, 1).attack_order = 4
	battle.events.clear()
	battle.use_move(first, _move(&"follow_me"), -1, 0, 0)
	assert_array(World.keys(battle.events)).contains(["wg.battle.failed"])
	assert_object(first.effect(&"center_of_attention")).is_null()


func test_the_center_of_attention_lasts_until_the_end_of_the_turn() -> void:
	var battle := _double(
		[&"aquamon", &"leafmon"], [&"follow_me", &"splash"], [&"plainmon", &"flamon"]
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(1))
	battle.play_turn()
	assert_object(battle.active(0, 0).effect(&"center_of_attention")).is_null()


# --- Helping Hand -------------------------------------------------------------


func test_helping_hand_gives_the_ally_s_move_half_again_its_power() -> void:
	var foes := [&"aquamon", &"flamon"]
	var battle := _double([&"plainmon", &"leafmon"], [&"helping_hand", &"tackle"], foes)
	battle.start()
	var helped := battle.active(0, 1)
	var target := battle.active(1, 0)
	var expected := BattleFormulas.damage(battle, helped, target, _move(&"tackle"), false, 60)
	battle.choose(WgBattleChoice.use(0, 0, 1))
	battle.choose(WgBattleChoice.use(1, 1, 0))
	var events := battle.play_turn()
	var said := _said(events, "wg.battle.helping_hand")
	assert_dict(said).is_equal({"pokemon": "Plainmon", "other": "Leafmon"})
	assert_int(int(_lost(events)[&"aquamon"])).is_equal(expected)
	# Until the end of the turn.
	assert_object(helped.effect(HelpingHand.MARK)).is_null()


func test_the_mark_raises_its_holder_s_moves_only() -> void:
	var battle := _double([&"plainmon", &"leafmon"], [&"tackle"], [&"aquamon", &"flamon"])
	battle.start()
	var mark := HelpingHand.new(HelpingHand.MARK)
	battle.active(0, 1).add_effect(mark)
	var target := battle.active(1, 0)
	var tackle := _move(&"tackle")
	assert_float(mark.base_power_multiplier(battle.active(0, 1), target, tackle, 40)).is_equal(1.5)
	assert_float(mark.base_power_multiplier(battle.active(0, 0), target, tackle, 40)).is_equal(1.0)
	var own := HelpingHand.new(&"helping_hand")
	battle.active(0, 0).add_effect(own)
	assert_float(own.base_power_multiplier(battle.active(0, 0), target, tackle, 40)).is_equal(1.0)


func test_helping_hand_fails_alone_or_when_the_ally_used_it_too() -> void:
	var battle := _double([&"plainmon", &"leafmon"], [&"helping_hand"], [&"aquamon", &"flamon"])
	battle.start()
	battle.choose(WgBattleChoice.use(0, 0, 1))
	battle.choose(WgBattleChoice.use(0, 0, 0))
	var keys := World.keys(battle.play_turn())
	assert_int(keys.count("wg.battle.helping_hand")).is_equal(1)
	assert_int(keys.count("wg.battle.failed")).is_equal(1)
	assert_int(keys.find("wg.battle.failed")).is_greater(keys.find("wg.battle.helping_hand"))
	var single := _double([&"plainmon"], [&"helping_hand"], [&"aquamon"])
	single.setup.double = false
	single.start()
	single.choose(WgBattleChoice.use(0))
	keys = World.keys(single.play_turn())
	assert_array(keys).contains(["wg.battle.failed"])
	assert_array(keys).not_contains(["wg.battle.helping_hand"])


func test_an_ally_already_helped_is_not_helped_twice() -> void:
	var battle := _double([&"plainmon", &"leafmon"], [&"helping_hand"], [&"aquamon", &"flamon"])
	battle.start()
	battle.active(0, 1).add_effect(HelpingHand.new(HelpingHand.MARK))
	battle.use_move(battle.active(0, 0), _move(&"helping_hand"), -1, 0, 1)
	var keys := World.keys(battle.events)
	assert_array(keys).contains(["wg.battle.no_effect"])
	assert_array(keys).not_contains(["wg.battle.helping_hand"])


# --- Heal Pulse, the walls ----------------------------------------------------


func test_heal_pulse_heals_an_ally() -> void:
	var battle := _double([&"plainmon", &"leafmon"], [&"heal_pulse"], [&"aquamon", &"flamon"])
	battle.start()
	var ally := battle.active(0, 1)
	ally.hp = 10
	battle.use_move(battle.active(0, 0), _move(&"heal_pulse"), -1, 0, 1)
	@warning_ignore("integer_division")
	assert_int(ally.hp).is_equal(10 + ally.max_hp / 2)


func test_a_wall_s_damage_in_a_double_by_the_config_s_double_factor() -> void:
	assert_float(WgBattleConfig.new().double_wall_factor).is_equal_approx(2.0 / 3.0, 0.0001)
	var battle := _double([&"plainmon", &"leafmon"], [&"tackle"], [&"aquamon", &"flamon"])
	battle.start()
	var own := battle.active(0, 0)
	var foe := battle.active(1, 0)
	var tackle := _move(&"tackle")
	var before := BattleFormulas.damage(battle, foe, own, tackle, false)
	battle.config.wall_factor = 0.0
	battle.config.double_wall_factor = 1.0
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"reflect", 0, 5))
	assert_int(BattleFormulas.damage(battle, foe, own, tackle, false)).is_equal(before)
	BattleStatuses.side_effect(battle, 0, &"reflect").kill()
	battle.config.double_wall_factor = 0.5
	BattleStatuses.add_side_effect(battle, 0, Wall.new(battle, &"reflect", 0, 5))
	assert_int(BattleFormulas.damage(battle, foe, own, tackle, false)).is_less(before)


# --- The added effect on its user ---------------------------------------------


func test_an_added_effect_on_its_user_is_drawn_once_on_several_targets() -> void:
	var battle := _double([&"plainmon"], [&"tackle"], [&"aquamon", &"flamon"])
	battle.start()
	var user := battle.active(0, 0)
	var foes: Array[WgBattler] = [battle.active(1, 0), battle.active(1, 1)]
	var raising := Counting.new()
	raising.proceed(battle, user, _move(&"loud_swing"), foes)
	assert_int(raising.drawn).is_equal(1)
	var burning := CountingSelf.new()
	burning.proceed(battle, user, _move(&"loud_swing"), foes)
	assert_int(burning.drawn).is_equal(1)
	# Working, it comes once.
	SelfStat.new().proceed(battle, user, _move(&"sure_swing"), foes)
	assert_int(user.stages[&"attack"]).is_equal(1)
	# On its targets, a draw for each, as the main games.
	var plain := CountingBasic.new()
	plain.proceed(battle, user, _move(&"heat_wave"), foes)
	assert_int(plain.drawn).is_equal(2)


class Counting:
	extends "res://addons/wildgrass/battle/procedures/self_stat.gd"
	var drawn := 0

	func effect_working(
		_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
	) -> bool:
		drawn += 1
		return false


class CountingSelf:
	extends "res://addons/wildgrass/battle/procedures/self_status.gd"
	var drawn := 0

	func effect_working(
		_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
	) -> bool:
		drawn += 1
		return false


class CountingBasic:
	extends "res://addons/wildgrass/battle/procedures/basic.gd"
	var drawn := 0

	func effect_working(
		_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
	) -> bool:
		drawn += 1
		return false
