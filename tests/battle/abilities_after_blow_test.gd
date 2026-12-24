extends GdUnitTestSuite

# The abilities of step 6d' (feature 33), after a blow or a status:
# Stamina, Weak Armor, Rattled (Intimidate too), Effect Spore, Poison
# Point, Steadfast, Moxie and its kind.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


## Notes each status given to its holder.
class Recorder:
	extends WgBattleEffect

	var given: Array[StringName] = []

	func on_post_status_change(
		_battle: WgBattle,
		status: StringName,
		target: WgBattler,
		_launcher: WgBattler,
		_move: WgMove
	) -> void:
		if target == holder:
			given.append(status)


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"], level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


## A battle of `kind` started, no critical hit, the damage's random factor
## at 100.
func _battle(own: Array, foe: Array, kind := &"wild") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The messages' keys, the banners ("ability plainmon") and the HP lost
## ("hp plainmon").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.battler.pokemon.species)
		elif event.kind == &"hp":
			found.append("hp %s" % event.battler.pokemon.species)
	return found


func _move(battle: WgBattle, id: StringName) -> WgMove:
	return battle.moves.find(id)


func _ability(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	return BattleField.ability_of(battle, battler)


## What `hook` adds to the battle's events.
func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return _told(battle.events)


## The next draw of `random` from 0 to `most`, leaving it as it is.
static func _next(random: RandomNumberGenerator, most: int) -> int:
	var probe := RandomNumberGenerator.new()
	probe.seed = random.seed
	probe.state = random.state
	return probe.randi_range(0, most)


# --- Stamina, Weak Armor -------------------------------------------------------------


func test_stamina_gains_defense_after_each_blow() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"tackle", &"swift", &"growl"])],
		[_mon(&"plainmon", {"ability": &"stamina"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	var hp := told.find("hp plainmon")
	assert_int(told.find("ability plainmon")).is_greater(hp)
	assert_int(told.find("wg.battle.stat.defense.rose.wild")).is_greater(
		told.find("ability plainmon")
	)
	assert_int(foe.stages[&"defense"]).is_equal(1)
	_turn(battle, 1)
	assert_int(foe.stages[&"defense"]).is_equal(2)
	# A status move is no blow.
	_turn(battle, 2)
	assert_int(foe.stages[&"defense"]).is_equal(2)
	# Nothing at +6; nor from itself, no one, or no move.
	var stamina := _ability(battle, foe)
	var tackle := _move(battle, &"tackle")
	foe.stages[&"defense"] = 6
	(
		assert_array(_told_by(battle, stamina.on_post_damage.bind(battle, foe, 1, own, tackle)))
		. is_empty()
	)
	foe.stages[&"defense"] = 0
	for hook: Callable in [
		stamina.on_post_damage.bind(battle, foe, 1, foe, tackle),
		stamina.on_post_damage.bind(battle, foe, 1, null, tackle),
		stamina.on_post_damage.bind(battle, foe, 1, own, null),
		stamina.on_post_damage.bind(battle, own, 1, own, tackle),
	]:
		assert_array(_told_by(battle, hook)).is_empty()
	assert_int(foe.stages[&"defense"]).is_equal(0)


func test_weak_armor_trades_defense_for_speed_after_a_physical_blow() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"tackle", &"swift"])],
		[_mon(&"plainmon", {"ability": &"weak_armor"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var told := _told(_turn(battle))
	(
		assert_array(told)
		. contains(
			[
				"ability plainmon",
				"wg.battle.stat.defense.fell.wild",
				"wg.battle.stat.speed.rose.wild",
			]
		)
	)
	assert_int(told.find("wg.battle.stat.speed.rose.wild")).is_greater(
		told.find("wg.battle.stat.defense.fell.wild")
	)
	assert_int(foe.stages[&"defense"]).is_equal(-1)
	assert_int(foe.stages[&"speed"]).is_equal(1)
	_turn(battle, 1)
	assert_int(foe.stages[&"speed"]).is_equal(1)
	var armor := _ability(battle, foe)
	var tackle := _move(battle, &"tackle")
	for hook: Callable in [
		armor.on_post_damage.bind(battle, foe, 1, foe, tackle),
		armor.on_post_damage.bind(battle, foe, 1, null, tackle),
		armor.on_post_damage.bind(battle, foe, 1, own, null),
		armor.on_post_damage.bind(battle, own, 1, own, tackle),
	]:
		assert_array(_told_by(battle, hook)).is_empty()


# --- Rattled -------------------------------------------------------------------------


func test_rattled_gains_speed_from_ghost_dark_and_bug_blows() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"crunch", &"lick", &"bug_bite", &"tackle"], 5)],
		[_mon(&"spookmon", {"ability": &"rattled"}, [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.types.assign([&"water"])
	var told := _told(_turn(battle))
	assert_array(told).contains(["ability spookmon", "wg.battle.stat.speed.rose.wild"])
	assert_int(foe.stages[&"speed"]).is_equal(1)
	_turn(battle, 1)
	_turn(battle, 2)
	assert_int(foe.stages[&"speed"]).is_equal(3)
	_turn(battle, 3)
	assert_int(foe.stages[&"speed"]).is_equal(3)
	var rattled := _ability(battle, foe)
	var crunch := _move(battle, &"crunch")
	for hook: Callable in [
		rattled.on_post_damage.bind(battle, foe, 1, foe, crunch),
		rattled.on_post_damage.bind(battle, foe, 1, null, crunch),
		rattled.on_post_damage.bind(battle, foe, 1, own, null),
		rattled.on_post_damage.bind(battle, own, 1, own, crunch),
	]:
		assert_array(_told_by(battle, hook)).is_empty()


func test_rattled_gains_speed_when_intimidate_lowers_its_attack() -> void:
	var battle := _world.battle(
		[_mon(&"plainmon", {"ability": &"intimidate"})],
		[_mon(&"flamon", {"ability": &"rattled"})],
		1,
		&"wild"
	)
	var told := _told(battle.start())
	(
		assert_array(told.slice(2))
		. is_equal(
			[
				"ability plainmon",
				"wg.battle.stat.attack.fell.wild",
				"ability flamon",
				"wg.battle.stat.speed.rose.wild",
			]
		)
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_int(foe.stages[&"speed"]).is_equal(1)
	# Its Attack not lowered: no Speed.
	foe.stages[&"attack"] = -6
	var intimidate := _ability(battle, own)
	var again := _told_by(battle, intimidate.on_switch_event.bind(battle, own, own))
	assert_array(again).is_equal(["ability plainmon", "wg.battle.stat.attack.min.wild"])
	assert_int(foe.stages[&"speed"]).is_equal(1)


# --- Effect Spore, Poison Point ------------------------------------------------------


func test_effect_spore_gives_a_contact_blow_s_user_a_status_three_times_in_ten() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"scratch"])], [_mon(&"plainmon", {"ability": &"effect_spore"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var spore := _ability(battle, foe)
	var scratch := _move(battle, &"scratch")
	var seen := {}
	for draw in 60:
		own.status = &""
		own.status_effect = null
		var drawn := _next(battle.random, 9)
		var told := _told_by(battle, spore.on_post_damage.bind(battle, foe, 1, own, scratch))
		var given: StringName = [&"poison", &"sleep", &"paralysis"][drawn] if drawn < 3 else &""
		assert_str(String(own.status)).is_equal(given)
		if given.is_empty():
			assert_array(told).is_empty()
		else:
			assert_array(told).is_equal(["ability plainmon", "wg.battle.status.%s" % given])
		seen[given] = true
	assert_int(seen.size()).is_equal(4)


func test_effect_spore_spares_some_and_draws_nothing_then() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"scratch"])], [_mon(&"plainmon", {"ability": &"effect_spore"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var spore := _ability(battle, foe)
	var scratch := _move(battle, &"scratch")
	var drawn := battle.random.state
	for hook: Callable in [
		spore.on_post_damage.bind(battle, foe, 1, own, _move(battle, &"tackle")),
		spore.on_post_damage.bind(battle, foe, 1, foe, scratch),
		spore.on_post_damage.bind(battle, foe, 1, null, scratch),
		spore.on_post_damage.bind(battle, foe, 1, own, null),
		spore.on_post_damage.bind(battle, own, 1, own, scratch),
	]:
		assert_array(_told_by(battle, hook)).is_empty()
	for spared: Dictionary in [
		{"types": [&"grass"]}, {"ability": &"overcoat"}, {"held_item": &"safety_goggles"}
	]:
		own.types.assign(spared.get("types", [&"normal"]))
		own.ability = spared.get("ability", &"")
		own.held_item = spared.get("held_item", &"")
		(
			assert_array(_told_by(battle, spore.on_post_damage.bind(battle, foe, 1, own, scratch)))
			. is_empty()
		)
	own.types.assign([&"normal"])
	own.ability = &""
	own.held_item = &""
	own.hp = 0
	(
		assert_array(_told_by(battle, spore.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_empty()
	)
	assert_int(battle.random.state).is_equal(drawn)
	# Drawn, but a status already: nothing said.
	own.hp = own.max_hp
	own.status = &"burn"
	for draw in 20:
		(
			assert_array(_told_by(battle, spore.on_post_damage.bind(battle, foe, 1, own, scratch)))
			. is_empty()
		)
	assert_int(battle.random.state).is_not_equal(drawn)
	assert_str(String(own.status)).is_equal("burn")


func test_poison_point_poisons_a_contact_blow_s_user_three_times_in_ten() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"scratch"])], [_mon(&"plainmon", {"ability": &"poison_point"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var point := _ability(battle, foe)
	var scratch := _move(battle, &"scratch")
	var poisoned := 0
	var edges := {}
	for draw in 3000:
		if edges.size() == 2:
			break
		own.status = &""
		own.status_effect = null
		var drawn := _next(battle.random, 99)
		if drawn in [29, 30]:
			edges[drawn] = true
		var told := _told_by(battle, point.on_post_damage.bind(battle, foe, 1, own, scratch))
		if drawn < 30:
			poisoned += 1
			assert_array(told).is_equal(["ability plainmon", "wg.battle.status.poison"])
		else:
			assert_array(told).is_empty()
	assert_int(edges.size()).is_equal(2)
	assert_int(poisoned).is_greater(0)
	# Nothing drawn when it can't poison, nor for another's move or none.
	var drawn_before := battle.random.state
	own.status = &""
	for hook: Callable in [
		point.on_post_damage.bind(battle, foe, 1, own, _move(battle, &"tackle")),
		point.on_post_damage.bind(battle, foe, 1, foe, scratch),
		point.on_post_damage.bind(battle, foe, 1, null, scratch),
		point.on_post_damage.bind(battle, foe, 1, own, null),
		point.on_post_damage.bind(battle, own, 1, own, scratch),
	]:
		assert_array(_told_by(battle, hook)).is_empty()
	own.types.assign([&"steel"])
	(
		assert_array(_told_by(battle, point.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_empty()
	)
	own.types.assign([&"normal"])
	own.status = &"burn"
	(
		assert_array(_told_by(battle, point.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_empty()
	)
	own.status = &""
	own.hp = 0
	(
		assert_array(_told_by(battle, point.on_post_damage.bind(battle, foe, 1, own, scratch)))
		. is_empty()
	)
	assert_int(battle.random.state).is_equal(drawn_before)


func test_a_blow_in_a_turn_asks_the_target_s_effects_after_it() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"scratch"], 100)],
		[_mon(&"plainmon", {"ability": &"poison_point"}, [&"splash"], 100)]
	)
	var own: WgBattler = battle.sides[0][0]
	var poisoned := false
	for turn in 12:
		var told := _told(_turn(battle))
		if not own.status.is_empty():
			poisoned = true
			var hp := told.find("hp plainmon")
			assert_int(told.find("ability plainmon")).is_greater(hp)
			break
	assert_bool(poisoned).is_true()


# --- Steadfast -----------------------------------------------------------------------


func test_steadfast_gains_speed_as_it_flinches() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"astonish"], 100)],
		[_mon(&"plainmon", {"ability": &"steadfast"}, [&"splash"], 50)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	# Not a Normal type, which Astonish (Ghost) doesn't touch.
	foe.types.assign([&"water"])
	var told := _told(_turn(battle))
	var rose := told.find("wg.battle.stat.speed.rose.wild")
	assert_int(rose).is_greater(told.find("ability plainmon"))
	assert_int(told.find("wg.battle.flinched.wild")).is_greater(rose)
	assert_int(foe.stages[&"speed"]).is_equal(1)
	# Another status, or another's flinch: nothing.
	var steadfast := _ability(battle, foe)
	assert_bool(Statuses.give_status(battle, foe, &"confusion", own)).is_true()
	assert_int(foe.stages[&"speed"]).is_equal(1)
	(
		assert_array(
			_told_by(
				battle, steadfast.on_post_status_change.bind(battle, &"flinch", own, foe, null)
			)
		)
		. is_empty()
	)


func test_a_status_given_asks_the_target_s_effects_after_it() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"steadfast"})])
	var foe: WgBattler = battle.sides[1][0]
	foe.acted = false
	foe.attack_order = 1
	(
		assert_array(_told_by(battle, func() -> void: Statuses.give_status(battle, foe, &"flinch")))
		. is_equal(["ability plainmon", "wg.battle.stat.speed.rose.wild"])
	)
	# Not given (after it acted): not asked.
	foe.effects.clear()
	foe.acted = true
	(
		assert_array(_told_by(battle, func() -> void: Statuses.give_status(battle, foe, &"flinch")))
		. is_empty()
	)


# --- Moxie ---------------------------------------------------------------------------


func test_moxie_gains_attack_making_a_foe_faint_while_the_battle_goes_on() -> void:
	for case: Array in [[&"moxie", &"attack"], [&"grim_neigh", &"special_attack"]]:
		var battle := _battle(
			[_mon(&"plainmon", {"ability": case[0]}, [&"tackle"], 100)],
			[_mon(&"plainmon", {}, [&"splash"], 2), _mon(&"plainmon", {}, [&"splash"], 2)],
			&"trainer"
		)
		var own: WgBattler = battle.sides[0][0]
		var told := _told(_turn(battle))
		var fainted := told.find("wg.battle.fainted.foe")
		assert_int(told.find("ability plainmon")).is_greater(fainted)
		assert_int(own.stages[case[1]]).is_equal(1)


func test_moxie_gains_nothing_on_the_last_blow_at_6_or_for_another() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"moxie"}, [&"tackle"], 100)],
		[_mon(&"plainmon", {}, [&"splash"], 2)]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(0)
	assert_bool(BattleField.can_go_on(battle)).is_false()
	var trainer := _battle(
		[_mon(&"plainmon", {"ability": &"moxie"}, [&"tackle"], 100), _mon()],
		[_mon(&"plainmon", {}, [&"splash"], 2), _mon(&"plainmon", {}, [&"splash"], 2)],
		&"trainer"
	)
	own = trainer.sides[0][0]
	foe = trainer.sides[1][0]
	assert_bool(BattleField.can_go_on(trainer)).is_true()
	foe.hp = 0
	assert_bool(BattleField.can_go_on(trainer)).is_true()
	var moxie := _ability(trainer, own)
	var tackle := _move(trainer, &"tackle")
	own.stages[&"attack"] = 6
	(
		assert_array(
			_told_by(trainer, moxie.on_post_damage_death.bind(trainer, foe, 1, own, tackle))
		)
		. is_empty()
	)
	own.stages[&"attack"] = 0
	for hook: Callable in [
		moxie.on_post_damage_death.bind(trainer, foe, 1, foe, tackle),
		moxie.on_post_damage_death.bind(trainer, own, 1, own, tackle),
		moxie.on_post_damage.bind(trainer, foe, 1, own, tackle),
	]:
		assert_array(_told_by(trainer, hook)).is_empty()
	own.hp = 0
	(
		assert_array(
			_told_by(trainer, moxie.on_post_damage_death.bind(trainer, foe, 1, own, tackle))
		)
		. is_empty()
	)
	own.hp = own.max_hp
	(
		assert_array(
			_told_by(trainer, moxie.on_post_damage_death.bind(trainer, foe, 1, own, tackle))
		)
		. is_equal(["ability plainmon", "wg.battle.stat.attack.rose"])
	)


func test_a_one_hit_ko_asks_the_effects_after_it() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"moxie"}, [&"guillotine"], 100)],
		[_mon(&"plainmon", {}, [&"splash"], 50), _mon(&"plainmon", {}, [&"splash"], 2)],
		&"trainer"
	)
	battle.config.ohko_chance = 100
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_int(own.stages[&"attack"]).is_equal(1)


func test_each_status_given_asks_after_it_none_refused() -> void:
	var battle := _battle([_mon()], [_mon()])
	var foe: WgBattler = battle.sides[1][0]
	var recorder := Recorder.new()
	foe.add_effect(recorder)
	foe.attack_order = 1
	assert_bool(Statuses.give_status(battle, foe, &"poison")).is_true()
	assert_bool(Statuses.give_status(battle, foe, &"burn")).is_false()
	assert_bool(Statuses.give_status(battle, foe, &"confusion")).is_true()
	assert_bool(Statuses.give_status(battle, foe, &"flinch")).is_true()
	foe.acted = true
	assert_bool(Statuses.give_status(battle, foe, &"flinch")).is_false()
	assert_array(recorder.given).is_equal([&"poison", &"confusion", &"flinch"])


func test_can_have_says_whether_a_status_could_be_given() -> void:
	var battle := _battle([_mon()], [_mon(&"toximon")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(Statuses.can_have(battle, own, &"poison")).is_true()
	assert_bool(Statuses.can_have(battle, foe, &"poison")).is_false()
	assert_bool(Statuses.can_have(battle, own, &"flinch")).is_false()
	own.status = &"sleep"
	assert_bool(Statuses.can_have(battle, own, &"burn")).is_false()
	own.status = &""
	own.hp = 0
	assert_bool(Statuses.can_have(battle, own, &"burn")).is_false()


func test_an_egg_doesn_t_let_a_battle_go_on() -> void:
	var egg := _mon()
	egg.steps_left = 100
	var battle := _battle([_mon()], [_mon(), egg], &"trainer")
	assert_bool(BattleField.can_go_on(battle)).is_true()
	battle.sides[1][0].hp = 0
	assert_bool(BattleField.can_go_on(battle)).is_false()
