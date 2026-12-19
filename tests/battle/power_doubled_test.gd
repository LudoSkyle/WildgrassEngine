extends GdUnitTestSuite

# The moves whose power doubles on a test of the target or the user (design
# 41, batch 2): Facade, Brine, Venoshock, Hex, Smelling Salts, Wake-Up Slap.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle started, no critical hit, the damage's random factor at
## 100: the player's aquamon knowing `known`, faster, against a flamon of
## level 100 splashing about; nothing said yet.
func _battle(known: Array) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"aquamon", known)], [_world.make(&"flamon", [&"splash"], 100)]
	)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.config.random_max = 100
	battle.config.sleep_min = 4
	battle.config.sleep_max = 4
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	battle.events.clear()
	return battle


## The power of `move_id` from the player's Pokémon on the foe.
func _power(battle: WgBattle, move_id: StringName) -> int:
	var move := _world.moves.find(move_id)
	return battle.procedures.procedure_for(move).power_of(
		battle, battle.sides[0][0], battle.sides[1][0], move
	)


## The damage of `move_id` from the player's Pokémon on the foe.
func _damage(battle: WgBattle, move_id: StringName) -> int:
	var move := _world.moves.find(move_id)
	return battle.procedures.procedure_for(move).damage_of(
		battle, battle.sides[0][0], battle.sides[1][0], move, false
	)


## A turn, the player's first move chosen: its events.
func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	return events


## The HP `battler` lost in `events`, blow by blow.
static func _lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler:
			found.append(event.from - event.to)
	return found


func test_facade_doubles_from_a_user_burnt_paralysed_or_poisoned() -> void:
	var battle := _battle([&"facade"])
	var own: WgBattler = battle.sides[0][0]
	assert_int(_power(battle, &"facade")).is_equal(40)
	for status: StringName in [&"burn", &"paralysis", &"poison", &"toxic"]:
		own.status = status
		assert_int(_power(battle, &"facade")).is_equal(80)
	for status: StringName in [&"sleep", &"freeze"]:
		own.status = status
		assert_int(_power(battle, &"facade")).is_equal(40)


func test_facade_reads_its_user_not_its_target() -> void:
	var battle := _battle([&"facade"])
	battle.sides[1][0].status = &"burn"
	assert_int(_power(battle, &"facade")).is_equal(40)


func test_brine_doubles_on_a_target_at_half_its_hp_or_less() -> void:
	var battle := _battle([&"brine"])
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = foe.max_hp / 2 + 1
	assert_int(_power(battle, &"brine")).is_equal(65)
	foe.hp = foe.max_hp / 2
	assert_int(_power(battle, &"brine")).is_equal(130)


func test_venoshock_doubles_its_power_on_a_target_poisoned() -> void:
	var battle := _battle([&"venoshock"])
	var foe: WgBattler = battle.sides[1][0]
	assert_int(_power(battle, &"venoshock")).is_equal(65)
	for status: StringName in [&"poison", &"toxic"]:
		foe.status = status
		assert_int(_power(battle, &"venoshock")).is_equal(130)
	foe.status = &"burn"
	assert_int(_power(battle, &"venoshock")).is_equal(65)


func test_hex_doubles_its_power_on_a_target_with_a_status() -> void:
	var battle := _battle([&"hex"])
	var foe: WgBattler = battle.sides[1][0]
	assert_int(_power(battle, &"hex")).is_equal(65)
	for status: StringName in [&"burn", &"paralysis", &"sleep", &"freeze", &"poison", &"toxic"]:
		foe.status = status
		assert_int(_power(battle, &"hex")).is_equal(130)


func test_hex_doubles_its_damage_on_a_target_of_comatose() -> void:
	var battle := _battle([&"hex"])
	var plain := _damage(battle, &"hex")
	battle.sides[1][0].ability = &"comatose"
	assert_int(_damage(battle, &"hex")).is_equal(plain * 2)
	assert_int(_power(battle, &"hex")).is_equal(65)


func test_the_doubled_power_is_the_blow_s() -> void:
	var battle := _battle([&"venoshock"])
	var foe: WgBattler = battle.sides[1][0]
	var plain := _damage(battle, &"venoshock")
	foe.status = &"poison"
	var doubled := _damage(battle, &"venoshock")
	assert_int(doubled).is_greater(plain)
	assert_array(_lost(_turn(battle), foe).slice(0, 1)).is_equal([doubled])


func test_smelling_salts_doubles_on_a_paralysed_target_then_cures_it() -> void:
	var battle := _battle([&"smelling_salts"])
	var foe: WgBattler = battle.sides[1][0]
	assert_int(_power(battle, &"smelling_salts")).is_equal(70)
	foe.status = &"paralysis"
	assert_int(_power(battle, &"smelling_salts")).is_equal(140)
	var keys := World.keys(_turn(battle))
	assert_str(foe.status).is_empty()
	assert_array(keys).contains(["wg.battle.cured.paralysis.wild"])
	assert_int(keys.find("wg.battle.cured.paralysis.wild")).is_greater(keys.find("wg.battle.used"))


func test_smelling_salts_cures_nothing_else() -> void:
	var battle := _battle([&"smelling_salts"])
	var foe: WgBattler = battle.sides[1][0]
	foe.status = &"burn"
	assert_int(_power(battle, &"smelling_salts")).is_equal(70)
	var keys := World.keys(_turn(battle))
	assert_str(foe.status).is_equal("burn")
	assert_array(keys).not_contains(["wg.battle.cured.burn.wild"])


func test_wake_up_slap_doubles_on_a_target_asleep_then_wakes_it() -> void:
	var battle := _battle([&"wake_up_slap"])
	var foe: WgBattler = battle.sides[1][0]
	assert_int(_power(battle, &"wake_up_slap")).is_equal(70)
	Statuses.give_status(battle, foe, &"sleep")
	assert_int(_power(battle, &"wake_up_slap")).is_equal(140)
	battle.events.clear()
	var keys := World.keys(_turn(battle))
	assert_str(foe.status).is_empty()
	assert_array(keys).contains(["wg.battle.woke_up.wild"])


func test_the_cure_is_sure_whatever_the_move_s_chance() -> void:
	var battle := _battle([&"smelling_salts"])
	_world.moves.find(&"smelling_salts").effect_chance = 1
	var foe: WgBattler = battle.sides[1][0]
	foe.status = &"paralysis"
	_turn(battle)
	assert_str(foe.status).is_empty()


func test_a_doll_s_blow_doubles_but_cures_nothing() -> void:
	var battle := _battle([&"smelling_salts"])
	var foe: WgBattler = battle.sides[1][0]
	foe.status = &"paralysis"
	foe.add_effect(Substitute.new(battle, foe))
	var keys := World.keys(_turn(battle))
	assert_str(foe.status).is_equal("paralysis")
	assert_array(keys).not_contains(["wg.battle.cured.paralysis.wild"])


func test_a_target_knocked_out_is_not_cured() -> void:
	var battle := _battle([&"smelling_salts"])
	var foe: WgBattler = battle.sides[1][0]
	foe.status = &"paralysis"
	foe.hp = 1
	var keys := World.keys(_turn(battle))
	assert_array(keys).not_contains(["wg.battle.cured.paralysis.wild"])
