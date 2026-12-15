extends GdUnitTestSuite

# Heal Block (design 39, batch 1): the move and its 5 turns, its holder's
# heal moves refused, and each heal of a battle through `can_heal()`:
# refused with words, refused in silence, or never refused.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(moves: Array = [&"splash"], more := {}) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, more)


## A wild battle started, no critical hit, the damage's random factor at
## 100.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	return battle


## A turn, the player's move `slot` chosen: what is said and shown.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return World.said(events)


## What `hook` adds to the battle's events.
static func _told_by(battle: WgBattle, hook: Callable) -> Array[String]:
	battle.events.clear()
	hook.call()
	return World.said(battle.events)


static func _block(battler: WgBattler) -> void:
	battler.add_effect(HealBlock.new())


# --- The move ------------------------------------------------------------------------


func test_heal_block_blocks_5_turns_a_second_renews_them_its_end_said_once() -> void:
	var battle := _battle([_mon([&"heal_block", &"splash"])], [_mon()])
	var foe: WgBattler = battle.sides[1][0]
	assert_array(_turn(battle)).contains(["wg.battle.heal_blocked.wild"])
	assert_array(_turn(battle)).contains(["wg.battle.heal_blocked.wild"])
	var blocking := foe.effects.filter(
		func(effect: WgBattleEffect) -> bool: return effect.name == &"heal_block"
	)
	assert_int(blocking.size()).is_equal(1)
	var ended: Array[bool] = []
	for turn in 5:
		ended.append("wg.battle.heal_block_ended.wild" in _turn(battle, 1))
	assert_array(ended).is_equal([false, false, false, true, false])
	assert_object(foe.effect(&"heal_block")).is_null()


func test_heal_block_fails_on_a_foe_behind_a_doll_an_infiltrator_s_goes_through() -> void:
	var battle := _battle([_mon([&"heal_block"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var doll := Substitute.new(battle, foe)
	foe.add_effect(doll)
	var doll_hp := doll.hp
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.heal_blocked.wild"])
	assert_object(foe.effect(&"heal_block")).is_null()
	assert_int(doll.hp).is_equal(doll_hp)
	own.ability = &"infiltrator"
	assert_array(_turn(battle)).contains(["wg.battle.heal_blocked.wild"])
	assert_object(foe.effect(&"heal_block")).is_not_null()


func test_heal_block_leaves_with_its_holder_unsaid() -> void:
	var battle := _battle([_mon(), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	_block(own)
	var events := battle.choose(WgBattleChoice.switch_to(1))
	events.append_array(battle.play_turn())
	assert_array(World.keys(events)).not_contains(["wg.battle.heal_block_ended"])
	assert_object(own.effect(&"heal_block")).is_null()


func test_heal_block_refuses_heal_moves_chosen_with_their_name_or_used_their_pp_kept() -> void:
	var battle := _battle([_mon([&"recover", &"giga_drain", &"tackle"])], [_mon([&"heal_block"])])
	var own: WgBattler = battle.sides[0][0]
	battle.sides[1][0].stages[&"speed"] = 6
	own.hp = 10
	# Chosen before the block came: refused as used, its PP kept.
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.heal_blocked", "wg.battle.heal_move_blocked"])
	assert_array(said).not_contains(["wg.battle.used", "hp plainmon"])
	assert_int(own.moves[0].pp).is_equal(own.moves[0].max_pp)
	assert_bool(own.history.back()["success"]).is_false()
	assert_int(own.hp).is_equal(10)
	# Chosen under it: refused, its name said; a drain too, not the rest.
	assert_array(battle.usable_moves(own)).is_equal([2])
	var events := battle.choose(WgBattleChoice.use(1))
	assert_array(World.keys(events)).is_equal(["wg.battle.heal_move_blocked"])
	assert_str(str(events[0].values["move"])).is_equal("Giga Drain")


# --- Refused, said -------------------------------------------------------------------


func test_a_heal_move_s_target_under_heal_block_heals_nothing_full_or_not() -> void:
	var battle := _battle([_mon([&"heal_pulse"])], [_mon()])
	var foe: WgBattler = battle.sides[1][0]
	_block(foe)
	for hp: int in [10, foe.max_hp]:
		foe.hp = hp
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.heal_prevented.wild"])
		assert_array(said).not_contains(["wg.battle.hp_restored.wild", "wg.battle.hp_full.wild"])
		assert_int(foe.hp).is_equal(hp)


func test_rain_dish_and_ice_body_under_heal_block_show_their_banner_and_heal_nothing() -> void:
	for case: Array in [[&"rain_dish", &"rain"], [&"ice_body", &"hail"]]:
		var battle := _battle([_mon([&"splash"], {"ability": case[0]})], [_mon()])
		battle.weather = Weather.new(case[1], 5)
		var own: WgBattler = battle.sides[0][0]
		var ability := BattleField.ability_of(battle, own)
		_block(own)
		own.hp = 10
		var told := _told_by(battle, ability.on_end_turn_event.bind(battle))
		assert_array(told).is_equal(["ability plainmon", "wg.battle.heal_prevented"])
		assert_int(own.hp).is_equal(10)
		own.hp = own.max_hp
		assert_array(_told_by(battle, ability.on_end_turn_event.bind(battle))).is_empty()


func test_water_absorb_volt_absorb_dry_skin_under_heal_block_take_the_move_heal_nothing() -> void:
	for case: Array in [
		[&"water_absorb", &"water_gun"],
		[&"volt_absorb", &"thunder_shock"],
		[&"dry_skin", &"water_gun"],
	]:
		var battle := _battle([_mon([case[1]])], [_mon([&"splash"], {"ability": case[0]})])
		var foe: WgBattler = battle.sides[1][0]
		_block(foe)
		for hp: int in [10, foe.max_hp]:
			foe.hp = hp
			var said := _turn(battle)
			assert_array(said).override_failure_message(str(case)).contains(
				["ability plainmon", "wg.battle.heal_prevented.wild"]
			)
			assert_array(said).not_contains(["wg.battle.hp_full.wild"])
			assert_int(foe.hp).override_failure_message(str(case)).is_equal(hp)


# --- Refused, unsaid -----------------------------------------------------------------


func test_a_drain_under_heal_block_heals_nothing_unsaid() -> void:
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 10
	_block(own)
	var given := [0]
	var drain := func() -> void: given[0] = BattleHealth.drain(battle, own, foe, 40, 2.0)
	assert_array(_told_by(battle, drain)).is_empty()
	assert_int(given[0]).is_equal(0)
	assert_int(own.hp).is_equal(10)


func test_leftovers_under_heal_block_give_nothing_unsaid() -> void:
	var battle := _battle([_mon([&"splash"], {"held_item": &"leftovers"})], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.hp = 10
	_block(own)
	var said := _turn(battle)
	assert_array(said).not_contains(
		["hp plainmon", "wg.battle.restored_with_item", "wg.battle.heal_prevented"]
	)
	assert_int(own.hp).is_equal(10)


func test_grassy_terrain_under_heal_block_gives_nothing_unsaid() -> void:
	var battle := _battle([_mon()], [_mon()])
	battle.terrain = Terrain.new(&"grassy_terrain", 5, battle)
	var own: WgBattler = battle.sides[0][0]
	own.hp = 10
	_block(own)
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.hp_restored", "wg.battle.heal_prevented"])
	assert_int(own.hp).is_equal(10)


func test_dry_skin_in_the_rain_under_heal_block_does_nothing_unsaid() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"dry_skin"})], [_mon()])
	battle.weather = Weather.new(&"rain", 5)
	var own: WgBattler = battle.sides[0][0]
	var ability := BattleField.ability_of(battle, own)
	own.hp = 10
	_block(own)
	assert_array(_told_by(battle, ability.on_end_turn_event.bind(battle))).is_empty()
	assert_int(own.hp).is_equal(10)


# --- Never refused -------------------------------------------------------------------


func test_regenerator_heals_its_holder_under_heal_block() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"regenerator"}), _mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.hp = 10
	_block(own)
	# Its leaving heard while still blocked: the block leaves with it after.
	BattleField.ability_of(battle, own).on_switch_event(battle, own, battle.sides[0][1])
	assert_int(own.hp).is_equal(10 + own.max_hp / 3)


func test_a_bag_s_potion_heals_under_heal_block() -> void:
	var potion := WgItem.new()
	potion.id = &"potion"
	potion.kind = &"heal"
	potion.name = "Potion"
	potion.battle_usable = true
	potion.data = {"hp": 20}
	_world.items.register(potion)
	_world.bag.add(&"potion", 1)
	var battle := _battle([_mon()], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	own.hp = 10
	_block(own)
	var events := battle.choose(WgBattleChoice.use_item(&"potion", 0))
	events.append_array(battle.play_turn())
	assert_array(World.keys(events)).contains(["wg.battle.hp_restored"])
	assert_array(World.keys(events)).not_contains(["wg.battle.heal_prevented"])
	assert_int(own.hp).is_equal(30)
