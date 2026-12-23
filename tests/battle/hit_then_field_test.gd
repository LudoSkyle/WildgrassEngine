extends GdUnitTestSuite

# The moves that hit, then act on the field, the team or the target
# (spec MOV-420 to MOV-430): Glitzy Glow, Baddy Bad, Stone Axe, Ceaseless
# Edge, Freezy Frost, Sappy Seed, Sparkly Swirl, Ice Spinner, Steel Roller,
# Eerie Spell, Upper Hand, Clear Smog, Hold Hands.

const World := preload("res://tests/support/battle_world.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Procedures := preload("res://addons/wildgrass/battle/field_and_team_procedures.gd")
const Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")

const FAILED := "wg.battle.failed"
const RESET := "wg.battle.stats_reset"
const SEEDED := "wg.battle.leech_seed.seeded"

var _world: World
var _said: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	var physical := WgMove.Category.PHYSICAL
	var special := WgMove.Category.SPECIAL
	for id: StringName in [
		&"glitzy_glow",
		&"baddy_bad",
		&"stone_axe",
		&"ceaseless_edge",
		&"freezy_frost",
		&"sappy_seed",
		&"sparkly_swirl",
		&"ice_spinner",
		&"steel_roller",
		&"clear_smog"
	]:
		_world._move(id, &"normal", physical, 40, {"effect": id})
	_world._move(
		&"eerie_spell",
		&"normal",
		special,
		40,
		{"effect": &"eerie_spell", "flags": [&"sound", &"bypasses_substitute"]}
	)
	_world._move(
		&"upper_hand",
		&"normal",
		physical,
		40,
		{
			"effect": &"upper_hand",
			"priority": 3,
			"effect_chance": 1,
			"statuses": [{"status": &"flinch", "chance": 100}]
		}
	)
	_world._move(&"rush_four", &"normal", physical, 40, {"priority": 4})
	_world._move(&"rush_three", &"normal", physical, 40, {"priority": 3})
	_world._move(&"wing", &"flying", physical, 40)
	var still := {"effect": &"do_nothing", "accuracy": 0, "target": &"user"}
	_world._move(&"be_still", &"normal", WgMove.Category.STATUS, 0, still)
	_world._move(&"celebrate", &"normal", WgMove.Category.STATUS, 0, still)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, species := &"plainmon", more := {}) -> WgPokemon:
	return _world.make(species, known, 50, more)


## A battle started, no critical hit, the player's first Pokémon first.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.setup.double = double
	battle.setup.player = "Ash"
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	_own(battle).set_basis(&"speed", 500)
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## A turn, the player's first Pokémon using its move in `slot`: the keys
## said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	_said = events
	return _keys()


## The keys last said, a wild Pokémon's as the player's.
func _keys() -> Array[String]:
	var found: Array[String] = []
	for key in World.keys(_said):
		found.append(key.trim_suffix(".wild"))
	return found


func _doll(battle: WgBattle, battler: WgBattler) -> Substitute:
	var doll := Substitute.new(battle, battler)
	battler.add_effect(doll)
	return doll


func _side(battle: WgBattle, side: int, effect_name: StringName) -> WgBattleEffect:
	return BattleStatuses.side_effect(battle, side, effect_name)


func test_the_service_has_each_procedure() -> void:
	for id: StringName in Procedures.PROCEDURES:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(
			Procedures.PROCEDURES[id]
		)


# --- Glitzy Glow, Baddy Bad ----------------------------------------------------


func test_glitzy_glow_and_baddy_bad_hit_then_raise_their_wall() -> void:
	for made: Array in [
		[&"glitzy_glow", &"light_screen", &"reflect"], [&"baddy_bad", &"reflect", &"light_screen"]
	]:
		var battle := _battle([_mon([made[0]])], [_mon([&"splash"])])
		var said := _turn(battle)
		assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
		assert_object(_side(battle, 0, made[1])).is_not_null()
		assert_object(_side(battle, 0, made[2])).is_null()
		assert_object(_side(battle, 1, made[1])).is_null()
		assert_array(said).contains(["wg.battle." + String(made[1])])
		# Up already: it hits, nothing more said.
		var before := _foe(battle).hp
		said = _turn(battle)
		assert_int(_foe(battle).hp).is_less(before)
		assert_array(said).not_contains(["wg.battle." + String(made[1]), FAILED])


func test_their_wall_stands_5_turns_8_with_a_light_clay_as_reflect_s() -> void:
	for clay: bool in [false, true]:
		var more := {"held_item": &"light_clay" if clay else &""}
		var battle := _battle(
			[_mon([&"baddy_bad", &"splash"], &"plainmon", more)], [_mon([&"splash"])]
		)
		_turn(battle)
		var turns := 1
		while _side(battle, 0, &"reflect") != null and turns < 20:
			_turn(battle, 1)
			turns += 1
		assert_int(turns).is_equal(8 if clay else 5)


func test_a_doll_taking_the_blow_keeps_all_that_follows_off() -> void:
	for id: StringName in [&"baddy_bad", &"stone_axe", &"ceaseless_edge", &"sappy_seed"]:
		var battle := _battle([_mon([id])], [_mon([&"splash"])])
		_doll(battle, _foe(battle))
		_turn(battle)
		assert_array(battle.side_effects[0]).is_empty()
		assert_array(battle.side_effects[1]).is_empty()
		assert_object(_foe(battle).effect(&"leech_seed")).is_null()


# --- Stone Axe, Ceaseless Edge -------------------------------------------------


func test_stone_axe_hits_then_scatters_stealth_rock_on_its_target_s_side() -> void:
	var battle := _battle([_mon([&"stone_axe"])], [_mon([&"splash"])])
	var said := _turn(battle)
	assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
	assert_object(_side(battle, 1, &"stealth_rock")).is_not_null()
	assert_object(_side(battle, 0, &"stealth_rock")).is_null()
	assert_array(said).contains(["wg.battle.stealth_rock.foe"])
	said = _turn(battle)
	assert_array(said).not_contains(["wg.battle.stealth_rock.foe", FAILED])
	assert_int(battle.side_effects[1].size()).is_equal(1)


func test_ceaseless_edge_adds_a_layer_of_spikes_three_at_most() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"ceaseless_edge"])])
	for count in 4:
		_own(battle).hp = _own(battle).max_hp
		var said := _turn(battle)
		var spikes := _side(battle, 0, &"spikes") as Spikes
		assert_int(spikes.layers).is_equal(mini(count + 1, 3))
		assert_bool("wg.battle.spikes" in said).is_equal(count < 3)
		assert_array(said).not_contains([FAILED])
	assert_object(_side(battle, 1, &"spikes")).is_null()


# --- Freezy Frost, Clear Smog --------------------------------------------------


func test_freezy_frost_hits_then_resets_every_stage_on_the_field() -> void:
	var battle := _battle(
		[_mon([&"freezy_frost"]), _mon([&"splash"])], [_mon([&"splash"]), _mon([&"splash"])], true
	)
	for battler: WgBattler in [_own(battle), battle.sides[0][1], battle.sides[1][1]]:
		battler.stages[&"attack"] = 2
	battle.choose(WgBattleChoice.use(0, 1, 0))
	_said = battle.choose(WgBattleChoice.use(0))
	_said.append_array(battle.play_turn())
	assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
	for battler in battle.fighting():
		assert_int(battler.stages.get(&"attack", 0)).is_equal(0)
	# Each told but the one with none.
	assert_int(_keys().count(RESET)).is_equal(3)


func test_freezy_frost_with_no_stage_only_hits() -> void:
	var battle := _battle([_mon([&"freezy_frost"])], [_mon([&"splash"])])
	var said := _turn(battle)
	assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
	assert_array(said).not_contains([RESET, FAILED])


func test_clear_smog_by_its_own_name_resets_its_target_alone() -> void:
	var battle := _battle([_mon([&"clear_smog"])], [_mon([&"splash"])])
	_own(battle).stages[&"defense"] = 1
	_foe(battle).stages[&"attack"] = 2
	_turn(battle)
	assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
	assert_int(_foe(battle).stages[&"attack"]).is_equal(0)
	assert_int(_own(battle).stages[&"defense"]).is_equal(1)


# --- Sappy Seed ----------------------------------------------------------------


func test_sappy_seed_hits_then_seeds_its_target_once() -> void:
	var battle := _battle([_mon([&"sappy_seed"])], [_mon([&"splash"])])
	_own(battle).hp = 10
	var said := _turn(battle)
	assert_object(_foe(battle).effect(&"leech_seed")).is_not_null()
	assert_array(said).contains([SEEDED])
	assert_int(_own(battle).hp).is_greater(10)
	said = _turn(battle)
	assert_array(said).not_contains([SEEDED, FAILED])


func test_sappy_seed_leaves_a_grass_type_and_one_knocked_out_unseeded() -> void:
	var battle := _battle([_mon([&"sappy_seed"])], [_mon([&"splash"], &"leafmon")])
	var said := _turn(battle)
	assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
	assert_object(_foe(battle).effect(&"leech_seed")).is_null()
	assert_array(said).not_contains([SEEDED])
	battle = _battle([_mon([&"sappy_seed"])], [_mon([&"splash"])])
	_foe(battle).hp = 1
	assert_array(_turn(battle)).not_contains([SEEDED])


# --- Sparkly Swirl -------------------------------------------------------------


func test_sparkly_swirl_hits_then_cures_its_user_s_party() -> void:
	var battle := _battle(
		[_mon([&"sparkly_swirl"]), _mon([&"splash"]), _mon([&"splash"])], [_mon([&"splash"])]
	)
	BattleStatuses.give_status(battle, _own(battle), &"burn")
	BattleStatuses.give_status(battle, _foe(battle), &"burn")
	var benched: WgBattler = battle.sides[0][1]
	benched.status = &"poison"
	var fallen: WgBattler = battle.sides[0][2]
	fallen.status = &"poison"
	fallen.hp = 0
	_turn(battle)
	assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
	assert_str(_own(battle).status).is_empty()
	assert_str(benched.status).is_empty()
	assert_str(fallen.status).is_equal("poison")
	assert_str(_foe(battle).status).is_equal("burn")


func test_sparkly_swirl_cures_another_trainer_s_ally_on_the_field_only() -> void:
	var battle := _battle(
		[_mon([&"sparkly_swirl"]), _mon([&"splash"]), _mon([&"splash"])],
		[_mon([&"splash"]), _mon([&"splash"])],
		true
	)
	# The two others an ally's.
	var ally: WgBattler = battle.sides[0][1]
	var its_other: WgBattler = battle.sides[0][2]
	ally.trainer_index = 1
	its_other.trainer_index = 1
	BattleStatuses.give_status(battle, ally, &"burn")
	its_other.status = &"poison"
	var none: Array[WgBattler] = [_foe(battle)]
	var move := _world.moves.find(&"sparkly_swirl")
	_world.battles.procedure_for(move).proceed(battle, _own(battle), move, none)
	assert_str(ally.status).is_empty()
	assert_str(its_other.status).is_equal("poison")


# --- Ice Spinner, Steel Roller -------------------------------------------------


func test_ice_spinner_and_steel_roller_hit_then_end_the_terrain() -> void:
	for id: StringName in [&"ice_spinner", &"steel_roller"]:
		var battle := _battle([_mon([id])], [_mon([&"splash"])])
		Terrain.start(battle, &"grassy_terrain", _foe(battle))
		var said := _turn(battle)
		assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
		assert_object(battle.terrain).is_null()
		assert_array(said).contains(["wg.battle.grassy_terrain.ended"])


func test_with_no_terrain_ice_spinner_only_hits_steel_roller_fails() -> void:
	var battle := _battle([_mon([&"ice_spinner", &"steel_roller"])], [_mon([&"splash"])])
	var said := _turn(battle)
	var left := _foe(battle).hp
	assert_int(left).is_less(_foe(battle).max_hp)
	assert_array(said).not_contains([FAILED])
	said = _turn(battle, 1)
	assert_int(_foe(battle).hp).is_equal(left)
	assert_array(said).contains([FAILED])


func test_the_ai_weighs_steel_roller_low_with_no_terrain_from_level_3() -> void:
	for level: int in [2, 3]:
		var battle := _world.battle(
			[_mon([&"splash"])], [_mon([&"steel_roller", &"ice_spinner"])], 1, &"trainer"
		)
		var trainer := WgTrainer.new()
		trainer.id = &"joey"
		trainer.name = "Joey"
		trainer.ai = level
		battle.setup.trainers.assign([trainer])
		battle.setup.trainer_bags.assign([{}])
		battle.start()
		var plain := _weight(battle, &"ice_spinner")
		if level == 2:
			assert_float(_weight(battle, &"steel_roller")).is_equal_approx(plain, 0.0001)
			continue
		assert_float(_weight(battle, &"steel_roller")).is_between(plain * 0.24, plain * 0.51)
		Terrain.start(battle, &"misty_terrain", _foe(battle))
		assert_float(_weight(battle, &"steel_roller")).is_equal_approx(plain, 0.0001)


func _weight(battle: WgBattle, id: StringName) -> float:
	var foe := _foe(battle)
	var move := _world.moves.find(id)
	return BattleAi.move_weight(battle, move, foe, BattleAi.aim(battle, move, foe))


# --- Eerie Spell ---------------------------------------------------------------


func test_eerie_spell_hits_then_takes_3_pp_from_its_target_s_last_move() -> void:
	var battle := _battle([_mon([&"eerie_spell"])], [_mon([&"tackle"])])
	# Before the foe has tried a move: it only hits.
	assert_array(_turn(battle)).not_contains(["wg.battle.spite", FAILED])
	var slot := _foe(battle).moves[0]
	assert_int(slot.pp).is_equal(9)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.spite"])
	assert_int(slot.pp).is_equal(5)
	# At most those left.
	slot.pp = 2
	_turn(battle)
	assert_int(slot.pp).is_equal(0)


func test_eerie_spell_goes_past_a_doll() -> void:
	var battle := _battle([_mon([&"eerie_spell"])], [_mon([&"splash"])])
	_turn(battle)
	_doll(battle, _foe(battle))
	var slot := _foe(battle).moves[0]
	_turn(battle)
	assert_int(slot.pp).is_equal(5)


# --- Upper Hand ----------------------------------------------------------------


func test_upper_hand_hits_and_flinches_a_foe_rushing_with_a_blow() -> void:
	for id: StringName in [&"quick_attack", &"rush_three"]:
		var battle := _battle([_mon([&"upper_hand"])], [_mon([id])])
		var said := _turn(battle)
		assert_int(_foe(battle).hp).is_less(_foe(battle).max_hp)
		assert_int(_own(battle).hp).is_equal(_own(battle).max_hp)
		assert_array(said).contains(["wg.battle.flinched"])


func test_upper_hand_fails_on_any_other_plan() -> void:
	for id: StringName in [&"tackle", &"splash", &"wide_guard", &"rush_four"]:
		var battle := _battle([_mon([&"upper_hand"])], [_mon([id])])
		var said := _turn(battle)
		assert_int(_foe(battle).hp).is_equal(_foe(battle).max_hp)
		assert_array(said).contains([FAILED])


func test_upper_hand_fails_on_a_foe_that_already_acted() -> void:
	var battle := _battle([_mon([&"upper_hand"])], [_mon([&"rush_three"])])
	_own(battle).set_basis(&"speed", 1)
	assert_array(_turn(battle)).contains([FAILED])
	assert_int(_foe(battle).hp).is_equal(_foe(battle).max_hp)


func test_upper_hand_fails_on_a_move_of_priority_4_put_off() -> void:
	var move := _world.moves.find(&"upper_hand")
	for id: StringName in [&"rush_three", &"rush_four"]:
		var battle := _battle([_mon([&"upper_hand"])], [_mon([id])])
		# Put off by Quash, it is still to act.
		_foe(battle).planned_move = _world.moves.find(id)
		var aimed: Array[WgBattler] = [_foe(battle)]
		var landed := _world.battles.procedure_for(move).proceed(battle, _own(battle), move, aimed)
		assert_bool(landed).is_equal(id == &"rush_three")


func test_upper_hand_counts_the_priority_an_ability_gives() -> void:
	for winged: bool in [true, false]:
		var more := {"ability": &"gale_wings" if winged else &""}
		var battle := _battle([_mon([&"upper_hand"])], [_mon([&"wing"], &"plainmon", more)])
		_turn(battle)
		assert_bool(_foe(battle).hp < _foe(battle).max_hp).is_equal(winged)


# --- Hold Hands ----------------------------------------------------------------


func test_do_nothing_says_nothing_but_celebrate_congratulates() -> void:
	var battle := _battle([_mon([&"be_still", &"celebrate"])], [_mon([&"tackle"])])
	assert_array(_turn(battle)).is_equal(["wg.battle.used", "wg.battle.used"])
	assert_array(_turn(battle, 1)).contains(["wg.battle.celebrate"])
