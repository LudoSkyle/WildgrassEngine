extends GdUnitTestSuite

# Leech Seed (design 39, batch 1): the seeding, who it doesn't affect, and
# the drain at each end of turn, to the seeder or the one on its place.

const World := preload("res://tests/support/battle_world.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const LeechSeed := preload("res://addons/wildgrass/battle/effects/leech_seed.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(moves: Array = [&"splash"], more := {}, species := &"plainmon") -> WgPokemon:
	return _world.make(species, moves, 50, more)


## A wild battle started.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	return battle


## A turn, the player's choice made: what is said and shown.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return World.said(events)


## The part of `battler`'s max HP drained each turn: an eighth.
static func _part(battler: WgBattler) -> int:
	@warning_ignore("integer_division")
	return maxi(battler.max_hp / 8, 1)


# --- The seeding ---------------------------------------------------------------------


func test_leech_seed_seeds_the_foe_then_drains_it_at_the_turn_s_end() -> void:
	var battle := _battle([_mon([&"leech_seed", &"splash"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 1
	var said := _turn(battle)
	var seeded := said.find("wg.battle.leech_seed.seeded.wild")
	var sapped := said.find("wg.battle.leech_seed.sapped.wild")
	var drained := said.find("wg.battle.drained.wild")
	assert_bool(0 <= seeded and seeded < sapped and sapped < drained).is_true()
	assert_int(foe.hp).is_equal(foe.max_hp - _part(foe))
	assert_int(own.hp).is_equal(1 + _part(foe))
	_turn(battle, WgBattleChoice.use(1))
	assert_int(foe.hp).is_equal(foe.max_hp - 2 * _part(foe))


func test_leech_seed_doesn_t_affect_a_grass_type_one_seeded_or_one_behind_a_doll() -> void:
	var grass := _battle([_mon([&"leech_seed"])], [_mon([&"splash"], {}, &"leafmon")])
	var leafy: WgBattler = grass.sides[1][0]
	assert_array(_turn(grass)).contains(["wg.battle.no_effect.wild"])
	assert_object(leafy.effect(&"leech_seed")).is_null()
	var twice := _battle([_mon([&"leech_seed"])], [_mon()])
	_turn(twice)
	var said := _turn(twice)
	assert_array(said).contains(["wg.battle.no_effect.wild"])
	assert_array(said).not_contains(["wg.battle.leech_seed.seeded.wild"])
	var doll := _battle([_mon([&"leech_seed"])], [_mon()])
	var foe: WgBattler = doll.sides[1][0]
	foe.add_effect(Substitute.new(doll, foe))
	assert_array(_turn(doll)).contains(["wg.battle.no_effect.wild"])
	assert_object(foe.effect(&"leech_seed")).is_null()


func test_an_infiltrator_s_leech_seed_seeds_one_behind_a_doll_as_the_main_games() -> void:
	var battle := _battle([_mon([&"leech_seed"], {"ability": &"infiltrator"})], [_mon()])
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(Substitute.new(battle, foe))
	assert_array(_turn(battle)).contains(["wg.battle.leech_seed.seeded.wild"])
	assert_object(foe.effect(&"leech_seed")).is_not_null()


# --- The drain -----------------------------------------------------------------------


func test_a_full_or_heal_blocked_seeder_heals_nothing_unsaid_the_foe_still_drained() -> void:
	var battle := _battle([_mon([&"leech_seed", &"splash"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.leech_seed.sapped.wild"])
	assert_array(said).not_contains(["wg.battle.drained.wild"])
	assert_int(foe.hp).is_equal(foe.max_hp - _part(foe))
	own.hp = 1
	own.add_effect(HealBlock.new())
	said = _turn(battle, WgBattleChoice.use(1))
	assert_array(said).not_contains(["wg.battle.drained.wild", "wg.battle.heal_prevented"])
	assert_int(own.hp).is_equal(1)
	assert_int(foe.hp).is_equal(foe.max_hp - 2 * _part(foe))


func test_the_seeder_gets_the_whole_part_past_what_the_seeded_had_left() -> void:
	var battle := _battle([_mon([&"leech_seed"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 1
	foe.hp = 1
	_turn(battle)
	assert_bool(foe.is_alive()).is_false()
	assert_int(own.hp).is_equal(1 + _part(foe))


func test_magic_guard_keeps_the_seeded_from_any_drain_unsaid() -> void:
	var battle := _battle([_mon([&"leech_seed"])], [_mon([&"splash"], {"ability": &"magic_guard"})])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 1
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.leech_seed.seeded.wild"])
	assert_array(said).not_contains(["wg.battle.leech_seed.sapped.wild"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(own.hp).is_equal(1)


func test_the_one_on_the_seeder_s_place_gets_the_hp_once_it_left() -> void:
	var battle := _battle([_mon([&"leech_seed"]), _mon()], [_mon()])
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	var next: WgBattler = battle.sides[0][1]
	next.hp = 1
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_int(next.hp).is_equal(1 + _part(foe))


func test_no_one_alive_on_the_seeder_s_place_drains_nothing() -> void:
	var battle := _battle([_mon([&"leech_seed"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(LeechSeed.new(own, _world.moves.find(&"leech_seed")))
	own.hp = 0
	var hp := foe.hp
	battle.events.clear()
	foe.effect(&"leech_seed").on_end_turn_event(battle)
	assert_array(World.said(battle.events)).is_empty()
	assert_int(foe.hp).is_equal(hp)


func test_the_seed_leaves_with_its_holder() -> void:
	var battle := _battle([_mon(), _mon()], [_mon([&"leech_seed"])])
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_object(own.effect(&"leech_seed")).is_not_null()
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_object(own.effect(&"leech_seed")).is_null()


func test_big_root_gives_the_seeder_1_3_times_the_part_the_seeded_losing_the_same() -> void:
	var battle := _battle([_mon([&"leech_seed"], {"held_item": &"big_root"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 1
	_turn(battle)
	assert_int(foe.hp).is_equal(foe.max_hp - _part(foe))
	assert_int(own.hp).is_equal(1 + floori(_part(foe) * 1.3))
