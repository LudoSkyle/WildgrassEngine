extends GdUnitTestSuite

# Design 41, batch 39: statuses kept, cured or read (Limber, Magma Armor,
# Poison Heal, Natural Cure, Healer, Bad Dreams), and answers to a faint
# by a blow (Aftermath, Innards Out, Beast Boost, Soul-Heart).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", species := &"plainmon") -> WgPokemon:
	return _world.make(species, [&"splash"], 50, {"ability": ability})


## A wild battle started.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.start()
	return battle


## A wild double started.
func _double(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.setup.double = true
	battle.start()
	return battle


## The messages' keys and the banners ("ability limber").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


## What `hook` adds to the battle's events.
func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


## Sets `battle`'s draws so its next `randf()` is `kept` (under 0.70) or not.
static func _drawf(battle: WgBattle, kept: bool) -> void:
	for seed in 1000:
		var probe := RandomNumberGenerator.new()
		probe.seed = seed
		if (probe.randf() < 0.70) == kept:
			battle.random.seed = seed
			return


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


func test_limber_and_magma_armor_keep_their_status_off_and_cure_it() -> void:
	var battle := _battle([_mon()], [_mon(&"limber")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var give := Statuses.give_status.bind(battle, foe, &"paralysis", own)
	assert_array(_told_by(battle, give)).is_equal(
		["ability limber", "wg.battle.cannot.paralysis.wild"]
	)
	assert_str(foe.status).is_empty()
	foe.status = &"paralysis"
	var cure := _ability(battle, foe).on_post_action_event.bind(battle)
	assert_array(_told_by(battle, cure)).is_equal(
		["ability limber", "wg.battle.cured.paralysis.wild"]
	)
	assert_str(foe.status).is_empty()
	foe.ability = &"magma_armor"
	assert_array(_told_by(battle, Statuses.give_status.bind(battle, foe, &"freeze", own))).is_equal(
		["ability magma_armor", "wg.battle.cannot.freeze.wild"]
	)
	assert_bool(Statuses.give_status(battle, foe, &"paralysis", own)).is_true()


func test_poison_heal_gives_back_an_eighth_instead_of_the_poison_s_damage() -> void:
	var battle := _battle([_mon()], [_mon(&"poison_heal")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	Statuses.give_status(battle, foe, &"poison", own)
	foe.hp = foe.max_hp - 30
	var turn_end := foe.status_effect.on_end_turn_event.bind(battle)
	assert_array(_told_by(battle, turn_end)).is_equal(
		["ability poison_heal", "wg.battle.hp_restored.wild"]
	)
	assert_int(foe.hp).is_equal(foe.max_hp - 30 + foe.max_hp / 8)
	foe.hp = foe.max_hp
	assert_array(_told_by(battle, turn_end)).is_empty()
	assert_int(foe.hp).is_equal(foe.max_hp)
	foe.hp = foe.max_hp - 30
	foe.add_effect(HealBlock.new())
	assert_array(_told_by(battle, turn_end)).is_empty()
	assert_int(foe.hp).is_equal(foe.max_hp - 30)


func test_poison_heal_gives_back_an_eighth_badly_poisoned_its_count_growing() -> void:
	var battle := _battle([_mon()], [_mon(&"poison_heal")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	Statuses.give_status(battle, foe, &"toxic", own)
	foe.hp = foe.max_hp / 2
	foe.status_effect.on_end_turn_event(battle)
	foe.status_effect.on_end_turn_event(battle)
	assert_int(foe.hp).is_equal(foe.max_hp / 2 + 2 * (foe.max_hp / 8))
	assert_int(foe.status_effect.get(&"count")).is_equal(2)
	foe.ability = &""
	var before := foe.hp
	foe.status_effect.on_end_turn_event(battle)
	assert_int(foe.hp).is_equal(before - foe.max_hp * 3 / battle.config.toxic_fraction)


func test_natural_cure_cures_its_holder_leaving_the_field_unsaid() -> void:
	var battle := _battle([_mon(&"natural_cure"), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var other: WgBattler = battle.sides[0][1]
	var cure := _ability(battle, own)
	own.status = &"burn"
	cure.on_switch_event(battle, own, own)
	cure.on_switch_event(battle, other, own)
	assert_str(own.status).is_equal(&"burn")
	assert_array(_told_by(battle, cure.on_switch_event.bind(battle, own, other))).is_empty()
	assert_str(own.status).is_empty()


func test_natural_cure_cures_on_a_switch_out() -> void:
	var battle := _battle([_mon(&"natural_cure"), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.status = &"poison"
	battle.choose(WgBattleChoice.switch_to(1))
	battle.play_turn()
	assert_str(own.status).is_empty()


func test_healer_cures_an_ally_s_status_three_times_in_ten() -> void:
	var battle := _double([_mon(&"healer"), _mon()], [_mon(), _mon()])
	var healer: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var hook := _ability(battle, healer).on_end_turn_event.bind(battle)
	ally.status = &"burn"
	foe.status = &"burn"
	_drawf(battle, true)
	assert_array(_told_by(battle, hook)).is_empty()
	assert_str(ally.status).is_equal(&"burn")
	_drawf(battle, false)
	assert_array(_told_by(battle, hook)).is_equal(["ability healer", "wg.battle.cured.burn"])
	assert_str(ally.status).is_empty()
	assert_str(foe.status).is_equal(&"burn")
	# Nothing drawn for an ally without a status, nor a fainted holder.
	var state := battle.random.state
	hook.call()
	ally.status = &"burn"
	healer.hp = 0
	hook.call()
	assert_int(battle.random.state).is_equal(state)
	assert_str(ally.status).is_equal(&"burn")


func test_bad_dreams_hurts_each_sleeping_foe_an_eighth_its_banner_once() -> void:
	var battle := _double([_mon(), _mon(&"comatose")], [_mon(&"bad_dreams"), _mon()])
	var sleeper: WgBattler = battle.sides[0][0]
	var comatose: WgBattler = battle.sides[0][1]
	var dreams: WgBattler = battle.sides[1][0]
	var ally: WgBattler = battle.sides[1][1]
	var hook := _ability(battle, dreams).on_end_turn_event.bind(battle)
	comatose.ability = &""
	assert_array(_told_by(battle, hook)).is_empty()
	comatose.ability = &"comatose"
	sleeper.status = &"sleep"
	ally.status = &"sleep"
	assert_array(_told_by(battle, hook)).is_equal(["ability bad_dreams"])
	assert_int(sleeper.hp).is_equal(sleeper.max_hp - sleeper.max_hp / 8)
	assert_int(comatose.hp).is_equal(comatose.max_hp - comatose.max_hp / 8)
	assert_int(ally.hp).is_equal(ally.max_hp)
	# Magic Guard keeps it off; with no other sleeper, no banner.
	sleeper.hp = sleeper.max_hp
	sleeper.ability = &"magic_guard"
	assert_array(_told_by(battle, hook)).is_equal(["ability bad_dreams"])
	assert_int(sleeper.hp).is_equal(sleeper.max_hp)
	comatose.ability = &"magic_guard"
	assert_array(_told_by(battle, hook)).is_empty()
	comatose.ability = &"comatose"
	dreams.hp = 0
	assert_array(_told_by(battle, hook)).is_empty()


func test_aftermath_hurts_a_contact_move_s_user_a_quarter_as_its_holder_faints() -> void:
	var battle := _battle([_mon()], [_mon(&"aftermath"), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var after := _ability(battle, foe)
	var scratch := battle.moves.find(&"scratch")
	foe.hp = 0
	for hook: Callable in [
		after.on_post_damage_death.bind(battle, foe, 1, own, battle.moves.find(&"tackle")),
		after.on_post_damage_death.bind(battle, foe, 1, foe, scratch),
		after.on_post_damage_death.bind(battle, foe, 1, null, scratch),
		after.on_post_damage_death.bind(battle, own, 1, foe, scratch),
	]:
		assert_array(_told_by(battle, hook)).is_empty()
	assert_int(own.hp).is_equal(own.max_hp)
	var hook := after.on_post_damage_death.bind(battle, foe, 1, own, scratch)
	assert_array(_told_by(battle, hook)).is_equal(["ability aftermath"])
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 4)
	own.ability = &"damp"
	assert_array(_told_by(battle, hook)).is_empty()
	own.ability = &"magic_guard"
	assert_array(_told_by(battle, hook)).is_empty()
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 4)
	own.ability = &""
	own.hp = 0
	assert_array(_told_by(battle, hook)).is_empty()


func test_innards_out_hurts_the_user_by_the_hp_its_holder_had_after_its_last_blow() -> void:
	var battle := _battle([_mon()], [_mon(&"innards_out"), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var innards := _ability(battle, foe)
	var tackle := battle.moves.find(&"tackle")
	foe.hp = 30
	innards.on_post_damage(battle, foe, 5, own, tackle)
	foe.hp = 20
	innards.on_post_damage(battle, foe, 5, foe, tackle)
	innards.on_post_damage(battle, foe, 5, own, null)
	innards.on_post_damage(battle, foe, 5, null, tackle)
	innards.on_post_damage(battle, own, 5, own, tackle)
	foe.hp = 12
	foe.hp = 0
	var hook := innards.on_post_damage_death.bind(battle, foe, 12, own, tackle)
	assert_array(_told_by(battle, hook)).is_equal(["ability innards_out"])
	assert_int(own.hp).is_equal(own.max_hp - 30)
	for other: Callable in [
		innards.on_post_damage_death.bind(battle, foe, 12, foe, tackle),
		innards.on_post_damage_death.bind(battle, foe, 12, own, null),
		innards.on_post_damage_death.bind(battle, own, 12, foe, tackle),
	]:
		assert_array(_told_by(battle, other)).is_empty()


func test_innards_out_leaves_a_user_with_magic_guard_unhurt() -> void:
	var battle := _battle([_mon(&"magic_guard")], [_mon(&"innards_out"), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 0
	var hook := _ability(battle, foe).on_post_damage_death.bind(
		battle, foe, 7, own, battle.moves.find(&"tackle")
	)
	assert_array(_told_by(battle, hook)).is_empty()
	assert_int(own.hp).is_equal(own.max_hp)


func test_innards_out_keeps_the_hp_its_holder_came_in_with_before_any_blow() -> void:
	var battle := _battle([_mon()], [_mon(&"innards_out"), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var came := foe.hp
	foe.hp = 7
	foe.hp = 0
	_ability(battle, foe).on_post_damage_death(battle, foe, 7, own, battle.moves.find(&"tackle"))
	assert_int(own.hp).is_equal(own.max_hp - mini(came, own.max_hp))


func test_beast_boost_raises_its_highest_stat_as_its_move_faints_another() -> void:
	var battle := _battle([_mon(&"beast_boost")], [_mon(), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var boost := _ability(battle, own)
	var tackle := battle.moves.find(&"tackle")
	own.set_basis(&"speed", 500)
	own.set_basis(&"special_defense", 500)
	foe.hp = 0
	var hook := boost.on_post_damage_death.bind(battle, foe, 1, own, tackle)
	assert_array(_told_by(battle, hook)).is_equal(
		["ability beast_boost", "wg.battle.stat.special_defense.rose"]
	)
	assert_int(own.stages[&"special_defense"]).is_equal(1)
	own.stages[&"special_defense"] = 6
	assert_array(_told_by(battle, hook)).is_empty()
	for other: Callable in [
		boost.on_post_damage_death.bind(battle, foe, 1, foe, tackle),
		boost.on_post_damage_death.bind(battle, own, 1, own, tackle),
	]:
		assert_array(_told_by(battle, other)).is_empty()


func test_beast_boost_takes_the_attack_on_a_tie_and_nothing_once_the_battle_is_won() -> void:
	var battle := _battle([_mon(&"beast_boost")], [_mon(), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	for stat: StringName in [&"attack", &"defense", &"special_attack", &"special_defense"]:
		own.set_basis(stat, 300)
	own.set_basis(&"speed", 299)
	foe.hp = 0
	var boost := _ability(battle, own)
	boost.on_post_damage_death(battle, foe, 1, own, battle.moves.find(&"tackle"))
	assert_int(own.stages[&"attack"]).is_equal(1)
	battle.sides[1][1].hp = 0
	var hook := boost.on_post_damage_death.bind(battle, foe, 1, own, battle.moves.find(&"tackle"))
	assert_array(_told_by(battle, hook)).is_empty()
	own.hp = 0
	battle.sides[1][1].hp = 1
	assert_array(_told_by(battle, hook)).is_empty()


func test_soul_heart_raises_its_sp_atk_as_any_other_pokemon_faints() -> void:
	var battle := _double([_mon(&"soul_heart"), _mon(), _mon()], [_mon(), _mon(), _mon()])
	var heart: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var soul := _ability(battle, heart)
	var rose := ["ability soul_heart", "wg.battle.stat.special_attack.rose"]
	assert_array(_told_by(battle, soul.on_battler_fainted.bind(battle, ally))).is_equal(rose)
	assert_array(_told_by(battle, soul.on_battler_fainted.bind(battle, foe))).is_equal(rose)
	assert_int(heart.stages[&"special_attack"]).is_equal(2)
	assert_array(_told_by(battle, soul.on_battler_fainted.bind(battle, heart))).is_empty()
	heart.stages[&"special_attack"] = 6
	assert_array(_told_by(battle, soul.on_battler_fainted.bind(battle, foe))).is_empty()
	heart.stages[&"special_attack"] = 0
	heart.hp = 0
	assert_array(_told_by(battle, soul.on_battler_fainted.bind(battle, foe))).is_empty()
	heart.hp = heart.max_hp
	for battler: WgBattler in battle.sides[1]:
		battler.hp = 0
	assert_array(_told_by(battle, soul.on_battler_fainted.bind(battle, foe))).is_empty()


func test_soul_heart_answers_a_foe_fainting_in_battle() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"scratch"], 50, {"ability": &"soul_heart"})],
		[_world.make(&"plainmon", [&"splash"], 2), _mon()],
		1,
		&"wild"
	)
	battle.start()
	var heart: WgBattler = battle.sides[0][0]
	battle.sides[1][0].hp = 1
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(heart.stages.get(&"special_attack", 0)).is_equal(1)
