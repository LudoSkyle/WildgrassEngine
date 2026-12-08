extends GdUnitTestSuite

# The abilities of step 6e''b (feature 33): a change of stages turned or
# answered (Contrary, Defiant), no indirect damage (Magic Guard), a foe
# kept in (Arena Trap).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Bound := preload("res://addons/wildgrass/battle/effects/bound.gd")
const Held := preload("res://addons/wildgrass/battle/effects/held.gd")
const Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const Toxic := preload("res://addons/wildgrass/battle/effects/toxic.gd")

var _world: World


## An effect telling each change of its battler's stages.
class Telling:
	extends WgBattleEffect

	var told: Array[int] = []

	func on_stat_change_post(
		_battle: WgBattle,
		_target: WgBattler,
		_stat: StringName,
		stages: int,
		_launcher: WgBattler,
		_move: WgMove
	) -> void:
		told.append(stages)


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", more := {}, moves: Array = [&"splash"], level := 50) -> WgPokemon:
	return _world.make(species, moves, level, more)


## A wild battle started, no critical hit, the damage's random factor at
## 100.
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


## `target`'s `stat` changed by `stages` from `launcher`, what it said.
func _change(
	battle: WgBattle, target: WgBattler, stat: StringName, stages: int, launcher: WgBattler
) -> Array[String]:
	return _told_by(battle, Statuses.change_stage.bind(battle, target, stat, stages, launcher))


# --- Contrary ---------------------------------------------------------------------------


func test_contrary_turns_every_change_of_its_stages() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"contrary"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_change(battle, own, &"attack", -1, foe)).is_equal(
		["ability plainmon", "wg.battle.stat.attack.rose"]
	)
	assert_int(own.stages[&"attack"]).is_equal(1)
	# Its own, and one from no one.
	_change(battle, own, &"speed", 2, own)
	assert_int(own.stages[&"speed"]).is_equal(-2)
	_change(battle, own, &"defense", -1, null)
	assert_int(own.stages[&"defense"]).is_equal(1)
	# Not another's.
	assert_array(_change(battle, foe, &"attack", -1, own)).not_contains(["ability plainmon"])
	assert_int(foe.stages[&"attack"]).is_equal(-1)
	# Asked about another: unturned.
	var contrary := _ability(battle, own)
	assert_int(contrary.on_stat_change(battle, foe, &"attack", -1, own, null)).is_equal(-1)
	# A mold breaker's: not turned.
	foe.ability = &"mold_breaker"
	_change(battle, own, &"special_attack", -1, foe)
	assert_int(own.stages[&"special_attack"]).is_equal(-1)


func test_contrary_turns_before_the_bounds_and_the_preventions() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"contrary"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	# At -6, lowered: it rises.
	own.stages[&"attack"] = -6
	assert_bool(Statuses.change_stage(battle, own, &"attack", -1, foe)).is_true()
	assert_int(own.stages[&"attack"]).is_equal(-5)
	# At +6, lowered: it can't rise any more.
	own.stages[&"defense"] = 6
	assert_array(_change(battle, own, &"defense", -1, foe)).is_equal(
		["ability plainmon", "wg.battle.stat.defense.max"]
	)
	# Mist keeps drops off: a drop turned is a rise.
	Statuses.add_side_effect(battle, 0, Mist.new(battle, 0))
	_change(battle, own, &"speed", -1, foe)
	assert_int(own.stages[&"speed"]).is_equal(1)


# --- Defiant ----------------------------------------------------------------------------


func test_defiant_raises_its_attack_when_a_foe_lowers_a_stage() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"defiant"}), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	(
		assert_array(_change(battle, foe, &"defense", -1, own))
		. is_equal(
			[
				"wg.battle.stat.defense.fell.wild",
				"ability plainmon",
				"wg.battle.stat.attack.rose_sharply.wild",
			]
		)
	)
	assert_int(foe.stages[&"attack"]).is_equal(2)
	# Each stage lowered; from no one (Gooey) too.
	_change(battle, foe, &"speed", -1, null)
	assert_int(foe.stages[&"attack"]).is_equal(4)
	# Not its own drop, an ally's, a rise, a drop kept off, another's.
	var ally: WgBattler = battle.sides[1][1]
	_change(battle, foe, &"speed", -1, foe)
	_change(battle, foe, &"speed", -1, ally)
	_change(battle, foe, &"speed", 1, own)
	foe.stages[&"accuracy"] = -6
	_change(battle, foe, &"accuracy", -1, own)
	_change(battle, own, &"speed", -1, foe)
	assert_int(foe.stages[&"attack"]).is_equal(4)
	var defiant := _ability(battle, foe)
	for launcher: WgBattler in [foe, null]:
		var hook := defiant.on_stat_change_post.bind(battle, own, &"speed", -1, launcher, null)
		assert_array(_told_by(battle, hook)).is_empty()
	# At +6: its banner, then it can't rise.
	foe.stages[&"attack"] = 6
	(
		assert_array(_change(battle, foe, &"defense", -1, own))
		. is_equal(
			[
				"wg.battle.stat.defense.fell.wild",
				"ability plainmon",
				"wg.battle.stat.attack.max.wild",
			]
		)
	)


# --- Magic Guard ------------------------------------------------------------------------


func test_magic_guard_takes_no_damage_from_statuses_or_wrap() -> void:
	var battle := _battle([_mon(&"plainmon", {"ability": &"magic_guard"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	for status: StringName in [&"poison", &"burn", &"toxic"]:
		battle.cure(own)
		Statuses.give_status(battle, own, status, foe)
		assert_array(_told_by(battle, own.status_effect.on_end_turn_event.bind(battle))).is_empty()
		assert_int(own.hp).is_equal(own.max_hp)
	# Bad poison's count still grows.
	own.status_effect.on_end_turn_event(battle)
	assert_int((own.status_effect as Toxic).count).is_equal(2)
	# A burn still halves its physical blows.
	battle.cure(own)
	Statuses.give_status(battle, own, &"burn", foe)
	var tackle := _move(battle, &"tackle")
	assert_float(own.status_effect.mod1_multiplier(own, foe, tackle, false)).is_equal(0.5)
	# Wrap.
	var bound := Bound.new(foe, _move(battle, &"wrap"), 4)
	own.add_effect(bound)
	assert_array(_told_by(battle, bound.on_end_turn_event.bind(battle))).is_empty()
	assert_int(own.hp).is_equal(own.max_hp)
	# Without it, each hurts.
	own.ability = &""
	own.status_effect.on_end_turn_event(battle)
	bound.on_end_turn_event(battle)
	assert_int(own.hp).is_less(own.max_hp)


func test_magic_guard_takes_no_recoil_crash_nor_spikes() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"magic_guard"}, [&"jump_kick", &"jab"])],
		[_mon(&"spookmon", {}, [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	(
		assert_array(_told_by(battle, func() -> void: BattleHealth.recoil(battle, own, 100, 4.0)))
		. is_empty()
	)
	assert_int(BattleHealth.recoil(battle, own, 100, 4.0)).is_equal(0)
	assert_int(own.hp).is_equal(own.max_hp)
	# Jump Kick on a Ghost: no crash.
	battle.choose(WgBattleChoice.use(0))
	assert_array(_told(battle.play_turn())).not_contains(["wg.battle.crashed"])
	assert_int(own.hp).is_equal(own.max_hp)
	own.ability = &""
	assert_int(BattleHealth.recoil(battle, own, 100, 4.0)).is_equal(25)
	# Spiky Shield: no harm with it.
	for ability: StringName in [&"magic_guard", &""]:
		battle = _battle(
			[_mon(&"plainmon", {}, [&"spiky_shield"])],
			[_mon(&"plainmon", {"ability": ability}, [&"jab"])]
		)
		var foe: WgBattler = battle.sides[1][0]
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
		assert_bool(foe.hp == foe.max_hp).is_equal(ability == &"magic_guard")


func test_magic_guard_crashes_without_it() -> void:
	var battle := _battle(
		[_mon(&"plainmon", {}, [&"jump_kick"])], [_mon(&"spookmon", {}, [&"splash"])]
	)
	var own: WgBattler = battle.sides[0][0]
	battle.choose(WgBattleChoice.use(0))
	assert_array(_told(battle.play_turn())).contains(["wg.battle.crashed"])
	assert_int(own.hp).is_less(own.max_hp)


# --- Arena Trap -------------------------------------------------------------------------


func test_arena_trap_keeps_a_foe_on_the_ground_from_leaving() -> void:
	var battle := _battle([_mon(), _mon()], [_mon(&"plainmon", {"ability": &"arena_trap"})])
	assert_array(_told(battle.choose(WgBattleChoice.run()))).is_equal(
		["ability plainmon", "wg.battle.cant_escape"]
	)
	assert_bool(battle.is_over()).is_false()
	assert_array(_told(battle.choose(WgBattleChoice.switch_to(1)))).is_equal(
		["ability plainmon", "wg.battle.cant_escape"]
	)
	assert_bool(battle.has_chosen()).is_false()


func test_arena_trap_lets_one_in_the_air_or_a_ghost_go() -> void:
	for species: StringName in [&"birdmon", &"spookmon"]:
		var battle := _battle([_mon(species)], [_mon(&"plainmon", {"ability": &"arena_trap"})])
		assert_array(_told(battle.choose(WgBattleChoice.run()))).not_contains(
			["wg.battle.cant_escape"]
		)
	# Run Away gets away.
	var battle := _battle(
		[_mon(&"plainmon", {"ability": &"run_away"})],
		[_mon(&"plainmon", {"ability": &"arena_trap"})]
	)
	battle.choose(WgBattleChoice.run())
	assert_bool(battle.is_over()).is_true()


func test_arena_trap_holds_only_a_foe_while_on_the_field() -> void:
	var battle := _battle([_mon()], [_mon(&"plainmon", {"ability": &"arena_trap"}), _mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var trap := _ability(battle, foe)
	assert_bool(trap.escape_refusal(battle, battle.sides[1][1], false)).is_false()
	assert_bool(trap.escape_refusal(battle, own, true)).is_true()
	foe.position = -1
	assert_bool(trap.escape_refusal(battle, own, true)).is_false()
	foe.position = 0
	foe.hp = 0
	assert_bool(trap.escape_refusal(battle, own, true)).is_false()


func test_a_foe_bound_or_held_doesn_t_hold_the_player() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(Bound.new(own, _move(battle, &"wrap"), 4))
	foe.add_effect(Held.new(own))
	assert_array(_told(battle.choose(WgBattleChoice.run()))).not_contains(["wg.battle.cant_escape"])


func test_a_change_of_stages_is_told_by_how_much_it_changed() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var telling := Telling.new()
	own.add_effect(telling)
	Statuses.change_stage(battle, own, &"attack", 2, own)
	own.stages[&"defense"] = -5
	Statuses.change_stage(battle, own, &"defense", -2, foe)
	# Bounded: not told.
	Statuses.change_stage(battle, own, &"defense", -1, foe)
	assert_array(telling.told).is_equal([2, -1])
