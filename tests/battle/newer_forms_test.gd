extends GdUnitTestSuite

# The moves of Generations 8 and 9 whose type or stats follow their user:
# Body Press, Shell Side Arm, Ivy Cudgel, Raging Bull, Aura Wheel
# (`newer_procedures.gd`).

const Newer := preload("res://tests/support/newer_battle.gd")
const World := preload("res://tests/support/battle_world.gd")
const Weighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")
const ShellSideArm := preload("res://addons/wildgrass/battle/procedures/shell_side_arm.gd")
const Wall := preload("res://addons/wildgrass/battle/effects/wall.gd")
const Field := preload("res://addons/wildgrass/battle/battle_field.gd")

var _newer: Newer


func before_test() -> void:
	_newer = Newer.new(self)


func after_test() -> void:
	_newer.free_all()


## The type `used` is played with from the player's Pokémon.
static func _type(battle: WgBattle, used: WgMove) -> String:
	return String(Newer.procedure(battle, used).played_move(battle, battle.sides[0][0], used).type)


# --- Body Press ---------------------------------------------------------------


func test_body_press_hits_with_its_user_s_defense_and_its_stages() -> void:
	var press := _newer.move(&"body_press", &"fighting", 80)
	var plain := _newer.move(&"plain_blow", &"fighting", 80, {"effect": &"basic"})
	var battle := _newer.duel([&"body_press"])
	var own: WgBattler = battle.sides[0][0]
	own.set_basis(&"attack", 100)
	own.set_basis(&"defense", 200)
	var usual := Newer.damage(battle, press)
	own.stages[&"attack"] = 2
	assert_int(Newer.damage(battle, press)).is_equal(usual)
	own.stages[&"attack"] = 0
	own.stages[&"defense"] = 2
	var raised := Newer.damage(battle, press)
	assert_int(raised).is_greater(usual)
	own.stages[&"defense"] = -2
	assert_int(Newer.damage(battle, press)).is_less(usual)
	# As a plain blow from as much Attack.
	own.stages[&"defense"] = 0
	own.set_basis(&"attack", 200)
	assert_int(Newer.damage(battle, plain)).is_equal(usual)


func test_a_critical_body_press_leaves_its_user_s_lowered_defense_out_not_its_raised() -> void:
	var press := _newer.move(&"body_press", &"fighting", 80)
	var battle := _newer.duel([&"body_press"])
	var own: WgBattler = battle.sides[0][0]
	var usual := Newer.damage(battle, press, true)
	own.stages[&"defense"] = -2
	assert_int(Newer.damage(battle, press, true)).is_equal(usual)
	own.stages[&"defense"] = 2
	assert_int(Newer.damage(battle, press, true)).is_greater(usual)
	assert_int(Newer.damage(battle, press, true)).is_greater(Newer.damage(battle, press))


func test_a_choice_band_strengthens_body_press() -> void:
	var press := _newer.move(&"body_press", &"fighting", 80)
	var bare := Newer.damage(_newer.duel([&"body_press"]), press)
	var band := _newer.duel(
		[&"body_press"], &"plainmon", &"plainmon", {"held_item": &"choice_band"}
	)
	assert_int(Newer.damage(band, press)).is_greater(bare)


# --- Shell Side Arm -----------------------------------------------------------


func test_shell_side_arm_strikes_as_the_harder_category_special_on_a_tie() -> void:
	var arm := _newer.move(&"shell_side_arm", &"normal", 90, {"category": WgMove.Category.SPECIAL})
	var battle := _newer.duel([&"shell_side_arm"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	for stat: StringName in [&"attack", &"special_attack"]:
		own.set_basis(stat, 100)
	for stat: StringName in [&"defense", &"special_defense"]:
		foe.set_basis(stat, 100)
	var special := WgMove.Category.SPECIAL
	var physical := WgMove.Category.PHYSICAL
	assert_int(ShellSideArm.struck_as(own, foe, arm).category).is_equal(special)
	own.set_basis(&"attack", 101)
	var played := ShellSideArm.struck_as(own, foe, arm)
	assert_int(played.category).is_equal(physical)
	assert_bool(played.has_flag(&"contact")).is_true()
	assert_bool(played.has_flag(&"protectable")).is_true()
	assert_bool(arm.has_flag(&"contact")).is_false()
	foe.stages[&"defense"] = 1
	# Special, it makes no contact, even when its data say it does.
	assert_bool(ShellSideArm.struck_as(own, foe, played).has_flag(&"contact")).is_false()
	assert_int(ShellSideArm.struck_as(own, foe, arm).category).is_equal(special)
	own.stages[&"attack"] = 2
	assert_int(ShellSideArm.struck_as(own, foe, arm).category).is_equal(physical)


func test_shell_side_arm_struck_physically_meets_a_contact_ability() -> void:
	var arm := _newer.move(&"shell_side_arm", &"normal", 20, {"category": WgMove.Category.SPECIAL})
	for attack: int in [1, 900]:
		var battle := _newer.duel(
			[&"shell_side_arm"], &"plainmon", &"plainmon", {}, {"ability": &"rough_skin"}
		)
		var own: WgBattler = battle.sides[0][0]
		own.set_basis(&"attack", attack)
		var events := Newer.play(battle, arm, [battle.sides[1][0]])
		assert_bool(Newer.lost(events, own).is_empty()).is_equal(attack == 1)


# --- Ivy Cudgel, Raging Bull, Aura Wheel --------------------------------------


func test_ivy_cudgel_takes_its_mask_s_type_else_its_own() -> void:
	var cudgel := _newer.move(&"ivy_cudgel", &"grass", 100)
	for case: Array in [
		[&"", "grass"],
		[&"leftovers", "grass"],
		[&"wellspring_mask", "water"],
		[&"hearthflame_mask", "fire"],
		[&"cornerstone_mask", "rock"],
	]:
		var battle := _newer.duel([&"ivy_cudgel"], &"plainmon", &"plainmon", {"held_item": case[0]})
		assert_str(_type(battle, cudgel)).is_equal(case[1])


func test_raging_bull_takes_its_user_s_form_s_type_and_breaks_the_walls() -> void:
	var bull := _newer.move(&"raging_bull", &"normal", 90)
	var battle := _newer.duel([&"raging_bull"], &"flamon")
	battle.config.form_moves["raging_bull"] = {"plainmon/3": {"type": "water"}}
	assert_str(_type(battle, bull)).is_equal("normal")
	(battle.sides[0][0] as WgBattler).form = 3
	assert_str(_type(battle, bull)).is_equal("water")
	battle.side_effects[1].append(Wall.new(battle, &"reflect", 1, 5))
	var keys := World.keys(Newer.turn(battle))
	assert_array(battle.side_effects[1]).is_empty()
	assert_array(keys).contains(["wg.battle.super_effective.wild"])
	assert_str(String(bull.type)).is_equal("normal")


func test_aura_wheel_is_one_species_and_takes_its_form_s_type_raising_its_speed() -> void:
	var wheel := _newer.move(
		&"aura_wheel", &"electric", 110, {"stat_changes": [{"stat": &"speed", "stages": 1}]}
	)
	var battle := _newer.duel([&"aura_wheel"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_array(World.keys(Newer.play(battle, wheel, [foe]))).is_equal(["wg.battle.failed"])
	battle.config.one_species_moves["aura_wheel"] = "plainmon"
	battle.config.form_moves["aura_wheel"] = {"plainmon/1": {"type": "bug"}}
	assert_str(_type(battle, wheel)).is_equal("electric")
	own.form = 1
	assert_str(_type(battle, wheel)).is_equal("bug")
	Newer.play(battle, wheel, [foe])
	assert_int(own.stages[&"speed"]).is_equal(1)
	assert_int(foe.stages[&"speed"]).is_equal(0)


func test_no_ability_changes_the_type_of_raging_bull_and_aura_wheel() -> void:
	for id: StringName in [&"raging_bull", &"aura_wheel"]:
		var used := _newer.move(id, &"electric", 90)
		var battle := _newer.duel([id], &"plainmon", &"plainmon", {"ability": &"normalize"})
		battle.config.form_moves[String(id)] = {"plainmon/1": {"type": "water"}}
		var own: WgBattler = battle.sides[0][0]
		var procedure := Newer.procedure(battle, used)
		var aimed: Array[WgBattler] = [battle.sides[1][0]]
		for form in 2:
			own.form = form
			var played := Field.played(battle, procedure, own, used, aimed)
			assert_str(String(played.type)).is_equal(["electric", "water"][form])


func test_no_ability_changes_the_type_of_ivy_cudgel() -> void:
	var cudgel := _newer.move(&"ivy_cudgel", &"grass", 100)
	for case: Array in [[&"", "grass"], [&"wellspring_mask", "water"]]:
		var more := {"ability": &"normalize", "held_item": case[0]}
		var battle := _newer.duel([&"ivy_cudgel"], &"plainmon", &"plainmon", more)
		var procedure := Newer.procedure(battle, cudgel)
		var aimed: Array[WgBattler] = [battle.sides[1][0]]
		var played := Field.played(battle, procedure, battle.sides[0][0], cudgel, aimed)
		assert_str(String(played.type)).is_equal(case[1])


func test_the_config_gives_the_forms_masks_and_species_of_these_moves() -> void:
	var config := WgBattleConfig.new()
	(
		assert_dict(config.form_moves["raging_bull"])
		. is_equal(
			{
				"tauros/1": {"type": "fighting"},
				"tauros/2": {"type": "fire"},
				"tauros/3": {"type": "water"},
			}
		)
	)
	assert_dict(config.form_moves["aura_wheel"]).is_equal({"morpeko/1": {"type": "dark"}})
	assert_str(config.one_species_moves["aura_wheel"]).is_equal("morpeko")


# --- The AI -------------------------------------------------------------------


func test_the_ai_weighs_body_press_by_its_user_s_defense() -> void:
	var press := _newer.move(&"body_press", &"fighting", 80)
	var battle := _newer.duel([&"body_press"])
	(battle.sides[0][0] as WgBattler).set_basis(&"defense", 400)
	(battle.sides[1][0] as WgBattler).set_basis(&"defense", 100)
	assert_float(Newer.weight(battle, press, 3)).is_equal_approx(2.0, 0.000001)
	assert_dict(battle.procedures.ai_weighing_of(&"body_press", 2)).is_empty()


func test_the_ai_weighs_shell_side_arm_as_it_would_strike() -> void:
	var arm := _newer.move(&"shell_side_arm", &"normal", 90, {"category": WgMove.Category.SPECIAL})
	var battle := _newer.duel([&"shell_side_arm"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.set_basis(&"attack", 400)
	own.set_basis(&"special_attack", 100)
	foe.set_basis(&"defense", 100)
	foe.set_basis(&"special_defense", 100)
	assert_float(Newer.weight(battle, arm, 3)).is_equal_approx(2.0, 0.000001)
	own.set_basis(&"attack", 50)
	assert_float(Newer.weight(battle, arm, 3)).is_equal_approx(1.0, 0.000001)
