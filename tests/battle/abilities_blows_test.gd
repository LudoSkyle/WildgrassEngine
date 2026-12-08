extends GdUnitTestSuite

# The abilities of step 6e' (feature 33), after a blow or a status: Static,
# Flame Body, Poison Touch, Gooey, Water Compaction, Anger Point,
# Synchronize.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"], level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	return battle


## The messages' keys and the banners ("ability plainmon").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.battler.pokemon.species)
	return found


## What `hook` adds to the battle's events.
func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


func _move(battle: WgBattle, id: StringName) -> WgMove:
	return battle.moves.find(id)


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


## The next draw of `random` from 0 to `most`, leaving it as it is.
static func _next(random: RandomNumberGenerator, most: int) -> int:
	var probe := RandomNumberGenerator.new()
	probe.seed = random.seed
	probe.state = random.state
	return probe.randi_range(0, most)


## A hit of `effect` on `foe` by `own`'s `move`, drawn until both sides of
## 30 came out; the statuses given, by draw.
func _draws(
	battle: WgBattle, effect: WgAbilityEffect, target: WgBattler, user: WgBattler, move: WgMove
) -> Dictionary:
	var found := {}
	for draw in 3000:
		if found.has(29) and found.has(30):
			break
		battle.cure(target if effect.holder == user else user)
		var drawn := _next(battle.random, 99)
		effect.on_post_damage(battle, target, 1, user, move)
		var given := (target if effect.holder == user else user).status
		if drawn < 30:
			assert_str(given).is_not_empty()
		else:
			assert_str(given).is_empty()
		found[drawn] = given
	return found


# --- Statuses --------------------------------------------------------------------------


func test_static_and_flame_body_give_their_status_three_times_in_ten() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"static"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var scratch := _move(battle, &"scratch")
	var found := _draws(battle, _ability(battle, foe), foe, own, scratch)
	assert_str(found[29]).is_equal(&"paralysis")
	foe.ability = &"flame_body"
	found = _draws(battle, _ability(battle, foe), foe, own, scratch)
	assert_str(found[29]).is_equal(&"burn")
	# A Fire type: nothing drawn.
	battle.cure(own)
	own.types.assign([&"fire"])
	var state := battle.random.state
	_ability(battle, foe).on_post_damage(battle, foe, 1, own, scratch)
	assert_int(battle.random.state).is_equal(state)


func test_poison_touch_poisons_the_target_of_its_contact_moves() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"poison_touch"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var touch := _ability(battle, own)
	var scratch := _move(battle, &"scratch")
	var found := _draws(battle, touch, foe, own, scratch)
	assert_str(found[29]).is_equal(&"poison")
	battle.cure(foe)
	while _next(battle.random, 99) >= 30:
		battle.random.randi()
	(
		assert_array(_told_by(battle, touch.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_equal(
			["ability plainmon", "wg.battle.status.poison.wild", "wg.battle.poison_touch.wild"]
		)
	)
	# Refused by the target's Immunity: no last line.
	battle.cure(foe)
	foe.ability = &"immunity"
	while _next(battle.random, 99) >= 30:
		battle.random.randi()
	(
		assert_array(_told_by(battle, touch.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_equal(["ability plainmon", "ability plainmon", "wg.battle.cannot.poison.wild"])
	)
	# Nothing drawn: another's move, no contact, on itself, the holder down,
	# a target that can't be poisoned.
	foe.ability = &""
	var state := battle.random.state
	for hook: Callable in [
		touch.on_post_damage.bind(battle, own, 1, foe, scratch),
		touch.on_post_damage.bind(battle, foe, 1, own, _move(battle, &"tackle")),
		touch.on_post_damage.bind(battle, own, 1, own, scratch),
		touch.on_post_damage.bind(battle, foe, 1, own, null),
		touch.on_post_damage.bind(battle, foe, 1, foe, scratch),
	]:
		assert_array(_told_by(battle, hook)).is_empty()
	var hp := own.hp
	own.hp = 0
	touch.on_post_damage(battle, foe, 1, own, scratch)
	own.hp = hp
	foe.types.assign([&"steel"])
	touch.on_post_damage(battle, foe, 1, own, scratch)
	assert_int(battle.random.state).is_equal(state)
	assert_str(foe.status).is_empty()


func test_synchronize_gives_its_status_back() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"synchronize"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var give := func(status: StringName, launcher: WgBattler) -> void:
		Statuses.give_status(battle, foe, status, launcher)
	(
		assert_array(_told_by(battle, give.bind(&"toxic", own)))
		. is_equal(
			[
				"wg.battle.status.toxic.wild",
				"ability plainmon",
				"wg.battle.synchronized",
				"wg.battle.status.toxic",
			]
		)
	)
	assert_str(own.status).is_equal(&"toxic")
	# Its own, none, sleep, or one the other has: nothing.
	for status: StringName in [&"burn", &"paralysis"]:
		battle.cure(foe)
		battle.cure(own)
		assert_array(_told_by(battle, give.bind(status, null))).is_equal(
			["wg.battle.status.%s.wild" % status]
		)
		battle.cure(foe)
		assert_array(_told_by(battle, give.bind(status, foe))).is_equal(
			["wg.battle.status.%s.wild" % status]
		)
		battle.cure(foe)
		give.call(status, own)
		assert_str(own.status).is_equal(status)
	battle.cure(foe)
	battle.cure(own)
	give.call(&"sleep", own)
	assert_str(own.status).is_empty()
	battle.cure(foe)
	own.status = &"poison"
	assert_array(_told_by(battle, give.bind(&"poison", own))).is_equal(
		["wg.battle.status.poison.wild"]
	)
	# Not on another, nor from itself (its hook asked directly).
	battle.cure(foe)
	battle.cure(own)
	var sync := _ability(battle, foe)
	for hook: Callable in [
		sync.on_post_status_change.bind(battle, &"poison", own, own, null),
		sync.on_post_status_change.bind(battle, &"poison", foe, foe, null),
	]:
		assert_array(_told_by(battle, hook)).is_empty()
	assert_str(own.status).is_empty()
	assert_str(foe.status).is_empty()
	# One that can't have it: its refusal said.
	battle.cure(foe)
	battle.cure(own)
	own.types.assign([&"electric"])
	(
		assert_array(_told_by(battle, give.bind(&"paralysis", own)))
		. is_equal(
			[
				"wg.battle.status.paralysis.wild",
				"ability plainmon",
				"wg.battle.synchronized",
				"wg.battle.cannot.paralysis",
			]
		)
	)


# --- Stages ----------------------------------------------------------------------------


func test_gooey_slows_a_contact_move_s_user() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"gooey"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var gooey := _ability(battle, foe)
	var scratch := _move(battle, &"scratch")
	(
		assert_array(_told_by(battle, gooey.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_equal(["ability plainmon", "wg.battle.stat.speed.fell"])
	)
	assert_int(own.stages[&"speed"]).is_equal(-1)
	for hook: Callable in [
		gooey.on_post_damage.bind(battle, foe, 1, own, _move(battle, &"tackle")),
		gooey.on_post_damage.bind(battle, own, 1, foe, scratch),
		gooey.on_post_damage.bind(battle, foe, 1, foe, scratch),
		gooey.on_post_damage.bind(battle, foe, 1, null, scratch),
		gooey.on_post_damage.bind(battle, foe, 1, own, null),
		gooey.on_post_damage.bind(battle, own, 1, own, scratch),
	]:
		assert_array(_told_by(battle, hook)).is_empty()
	assert_int(own.stages[&"speed"]).is_equal(-1)
	own.stages[&"speed"] = -6
	(
		assert_array(_told_by(battle, gooey.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_empty()
	)
	own.stages[&"speed"] = 0
	own.hp = 0
	(
		assert_array(_told_by(battle, gooey.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_empty()
	)
	# Long Reach touches nothing.
	own.hp = own.max_hp
	own.ability = &"long_reach"
	(
		assert_array(_told_by(battle, gooey.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_empty()
	)


func test_water_compaction_hardens_after_a_water_move() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"water_compaction"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var sand := _ability(battle, foe)
	var water := _move(battle, &"water_gun")
	assert_array(_told_by(battle, sand.on_post_damage.bind(battle, foe, 1, own, water))).is_equal(
		["ability plainmon", "wg.battle.stat.defense.rose_sharply.wild"]
	)
	assert_int(foe.stages[&"defense"]).is_equal(2)
	for hook: Callable in [
		sand.on_post_damage.bind(battle, foe, 1, own, _move(battle, &"tackle")),
		sand.on_post_damage.bind(battle, own, 1, foe, water),
		sand.on_post_damage.bind(battle, foe, 1, null, water),
	]:
		assert_array(_told_by(battle, hook)).is_empty()
	foe.stages[&"defense"] = 6
	assert_array(_told_by(battle, sand.on_post_damage.bind(battle, foe, 1, own, water))).is_empty()


func test_anger_point_maxes_its_attack_on_a_critical_hit() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"anger_point"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var tackle := _move(battle, &"tackle")
	var blow := func(critical: bool) -> void:
		BattleFormulas.after_blow(battle, own, tackle, foe, 1, critical)
	assert_array(_told_by(battle, blow.bind(false))).is_empty()
	assert_bool(foe.critical_taken).is_false()
	assert_array(_told_by(battle, blow.bind(true))).is_equal(
		["ability plainmon", "wg.battle.stat.attack.rose_drastically.wild"]
	)
	assert_bool(foe.critical_taken).is_true()
	assert_int(foe.stages[&"attack"]).is_equal(6)
	assert_array(_told_by(battle, blow.bind(true))).is_empty()
	# From -6 too; not its own blow.
	foe.stages[&"attack"] = -6
	blow.call(true)
	assert_int(foe.stages[&"attack"]).is_equal(6)
	foe.stages[&"attack"] = 0
	_ability(battle, foe).on_post_damage(battle, foe, 1, foe, tackle)
	assert_int(foe.stages[&"attack"]).is_equal(0)


func test_a_critical_hit_in_a_turn_angers_it() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"tackle"])], [_mon(&"plainmon", {"ability": &"anger_point"})]
	)
	battle.config.critical_rates.assign([100000])
	var foe: WgBattler = battle.sides[1][0]
	battle.choose(WgBattleChoice.use(0))
	var told := _told(battle.play_turn())
	assert_array(told).contains(
		["wg.battle.critical", "ability plainmon", "wg.battle.stat.attack.rose_drastically.wild"]
	)
	assert_int(foe.stages[&"attack"]).is_equal(6)
