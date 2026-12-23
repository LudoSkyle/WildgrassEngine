extends GdUnitTestSuite

# The moves on the team, the stats, the held items and the abilities
# (spec MOV-430 to MOV-437): Clangorous Soul, Fillet Away, Take Heart, Life
# Dew, Jungle Healing, Stuff Cheeks, Teatime, Corrosive Gas, Doodle, Dragon
# Cheer.

const World := preload("res://tests/support/battle_world.gd")
const BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const MagicRoom := preload("res://addons/wildgrass/battle/effects/magic_room.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

const FAILED := "wg.battle.failed"
const RESTORED := "wg.battle.hp_restored"
const FIVE: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]

var _world: World
var _said: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var on_user := {"accuracy": 0, "target": &"user"}
	for id: StringName in [&"clangorous_soul", &"fillet_away", &"stuff_cheeks"]:
		_world._move(id, &"normal", status, 0, on_user.merged({"effect": id}))
	var raised := {"effect": &"take_heart", "stat_changes": [{"stat": &"defense", "stages": 1}]}
	_world._move(&"take_heart", &"psychic", status, 0, on_user.merged(raised))
	for id: StringName in [&"life_dew", &"jungle_healing"]:
		var team := {"accuracy": 0, "target": &"all_ally", "effect": id}
		_world._move(id, &"water", status, 0, team)
	var everyone := {"accuracy": 0, "target": &"all_pokemon", "effect": &"teatime"}
	_world._move(&"teatime", &"normal", status, 0, everyone)
	var around := {"target": &"adjacent_all_pokemon", "effect": &"corrosive_gas"}
	_world._move(&"corrosive_gas", &"poison", status, 0, around)
	_world._move(&"doodle", &"normal", status, 0, {"accuracy": 0, "effect": &"doodle"})
	var cheer := {"accuracy": 0, "target": &"adjacent_ally", "effect": &"dragon_cheer"}
	_world._move(&"dragon_cheer", &"dragon", status, 0, cheer)
	_world._move(&"copycat_mind", &"normal", status, 0, {"accuracy": 0, "effect": &"psych_up"})
	for id: StringName in [&"sitrus_berry", &"odd_berry", &"leftovers"]:
		var item := WgItem.new()
		item.id = id
		item.kind = &"heal"
		item.name = String(id).capitalize()
		item.battle_usable = true
		item.data = {} if id == &"leftovers" else {"berry": {}, "hp": 10}
		_world.items.register(item)
	for id: StringName in [&"levitate", &"sturdy"]:
		var ability := WgAbility.new()
		ability.id = id
		ability.name = String(id).capitalize()
		_world.abilities.register(ability)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, more := {}, species := &"plainmon") -> WgPokemon:
	return _world.make(species, known, 50, more)


## A battle started, no critical hit, the player's first Pokémon first.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	_own(battle).set_basis(&"speed", 500)
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _ally(battle: WgBattle) -> WgBattler:
	return battle.sides[0][1]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## A turn, the player's first Pokémon using its move in `slot`: the keys
## said, a wild Pokémon's as the player's.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	_said = battle.choose(WgBattleChoice.use(slot))
	if battle.places() > 1:
		_said.append_array(battle.choose(WgBattleChoice.use(0)))
	_said.append_array(battle.play_turn())
	var found: Array[String] = []
	for key in World.keys(_said):
		found.append(key.trim_suffix(".wild"))
	return found


## The foe's weight for its move `id`, in a trainer's battle of AI 1.
func _weight(battle: WgBattle, id: StringName) -> float:
	var trainer := WgTrainer.new()
	trainer.id = &"joey"
	trainer.name = "Joey"
	trainer.ai = 1
	battle.setup.trainers.assign([trainer])
	battle.setup.trainer_bags.assign([{}])
	var foe := _foe(battle)
	var move := _world.moves.find(id)
	return BattleAi.move_weight(battle, move, foe, BattleAi.aim(battle, move, foe))


# --- Clangorous Soul, Fillet Away ----------------------------------------------


func test_clangorous_soul_raises_five_stats_for_a_third_of_its_hp() -> void:
	var battle := _battle([_mon([&"clangorous_soul"])], [_mon([&"splash"])])
	var own := _own(battle)
	var most := own.max_hp
	_turn(battle)
	for stat in FIVE:
		assert_int(own.stages[stat]).is_equal(1)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(most - most / 3)


func test_fillet_away_raises_three_stats_once_by_two_for_half_its_hp() -> void:
	var battle := _battle([_mon([&"fillet_away"])], [_mon([&"splash"])])
	var own := _own(battle)
	_turn(battle)
	for stat in FIVE:
		var raised := stat in [&"attack", &"special_attack", &"speed"]
		assert_int(own.stages[stat]).is_equal(2 if raised else 0)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - own.max_hp / 2)


func test_the_move_s_own_stages_win() -> void:
	var move := _world.moves.find(&"fillet_away")
	move.stat_changes.assign([{"stat": &"defense", "stages": 3}])
	var battle := _battle([_mon([&"fillet_away"])], [_mon([&"splash"])])
	_turn(battle)
	assert_int(_own(battle).stages[&"defense"]).is_equal(3)
	assert_int(_own(battle).stages[&"attack"]).is_equal(0)


func test_they_fail_at_the_hp_they_cost_not_one_above() -> void:
	for made: Array in [[&"clangorous_soul", 3], [&"fillet_away", 2]]:
		var part: int = made[1]
		for more: int in [0, 1]:
			var battle := _battle([_mon([made[0]])], [_mon([&"splash"])])
			var own := _own(battle)
			own.max_hp = 150
			@warning_ignore("integer_division")
			own.hp = 150 / part + more
			var said := _turn(battle)
			assert_bool(FAILED in said).is_equal(more == 0)
			assert_bool(own.stages[&"attack"] > 0).is_equal(more == 1)
			assert_bool(own.is_alive()).is_true()


func test_they_fail_when_none_of_their_stats_can_rise() -> void:
	var battle := _battle([_mon([&"fillet_away"])], [_mon([&"splash"])])
	var own := _own(battle)
	for stat: StringName in [&"attack", &"special_attack", &"speed"]:
		own.stages[stat] = 6
	assert_array(_turn(battle)).contains([FAILED])
	assert_int(own.hp).is_equal(own.max_hp)
	own.stages[&"speed"] = 5
	assert_array(_turn(battle)).not_contains([FAILED])
	assert_int(own.stages[&"speed"]).is_equal(6)


# --- Take Heart, Life Dew, Jungle Healing --------------------------------------


func test_take_heart_raises_its_stats_and_cures_its_user() -> void:
	var battle := _battle([_mon([&"take_heart"])], [_mon([&"splash"])])
	BattleStatuses.give_status(battle, _own(battle), &"burn")
	battle.events.clear()
	var said := _turn(battle)
	assert_int(_own(battle).stages[&"defense"]).is_equal(1)
	assert_str(_own(battle).status).is_empty()
	assert_array(said).contains(["wg.battle.cured.burn"])


func test_life_dew_heals_its_user_and_its_ally_a_quarter() -> void:
	var battle := _battle(
		[_mon([&"life_dew"]), _mon([&"splash"])], [_mon([&"splash"]), _mon([&"splash"])], true
	)
	for battler: WgBattler in battle.fighting():
		battler.hp = 10
	_ally(battle).add_effect(Substitute.new(battle, _ally(battle)))
	_ally(battle).status = &"paralysis"
	var said := _turn(battle)
	@warning_ignore("integer_division")
	var quarter := _own(battle).max_hp / 4
	assert_int(_own(battle).hp).is_equal(10 + quarter)
	assert_int(_ally(battle).hp).is_equal(10 + quarter)
	assert_int(_foe(battle).hp).is_equal(10)
	assert_int(said.count(RESTORED)).is_equal(2)
	assert_str(_ally(battle).status).is_equal("paralysis")


func test_jungle_healing_cures_them_too_at_full_hp_or_not() -> void:
	var battle := _battle(
		[_mon([&"jungle_healing"]), _mon([&"splash"])], [_mon([&"splash"]), _mon([&"splash"])], true
	)
	for battler: WgBattler in [_own(battle), _ally(battle), _foe(battle)]:
		BattleStatuses.give_status(battle, battler, &"poison")
	_own(battle).hp = 10
	_turn(battle)
	@warning_ignore("integer_division")
	assert_int(_own(battle).hp).is_equal(10 + _own(battle).max_hp / 4)
	assert_str(_own(battle).status).is_empty()
	assert_str(_ally(battle).status).is_empty()
	assert_str(_foe(battle).status).is_equal("poison")


func test_they_worked_if_they_healed_or_jungle_healing_cured() -> void:
	for id: StringName in [&"life_dew", &"jungle_healing"]:
		var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
		var own := _own(battle)
		var move := _world.moves.find(id)
		var team: Array[WgBattler] = [own]
		var procedure := _world.battles.procedure_for(move)
		assert_bool(procedure.proceed(battle, own, move, team)).is_false()
		own.status = &"burn"
		assert_bool(procedure.proceed(battle, own, move, team)).is_equal(id == &"jungle_healing")
		own.hp = 10
		assert_bool(procedure.proceed(battle, own, move, team)).is_true()


# --- Stuff Cheeks, Teatime -----------------------------------------------------


func test_stuff_cheeks_eats_its_berry_then_raises_defense_by_two() -> void:
	for kept_off: StringName in [&"", &"unnerve", &"magic_room"]:
		var battle := _battle(
			[_mon([&"stuff_cheeks"], {"held_item": &"sitrus_berry"})],
			[_mon([&"splash"], {"ability": kept_off if kept_off == &"unnerve" else &""})]
		)
		if kept_off == &"magic_room":
			battle.field_effects.append(MagicRoom.new(50))
		var own := _own(battle)
		own.hp -= 60
		var before := own.hp
		_turn(battle)
		assert_int(own.hp).is_greater(before)
		assert_int(own.stages[&"defense"]).is_equal(2)
		assert_str(own.held_item).is_empty()
		assert_str(own.kept_item).is_empty()
		assert_bool(own.ate_berry).is_true()


func test_stuff_cheeks_wakes_cheek_pouch_once() -> void:
	var battle := _battle(
		[_mon([&"stuff_cheeks"], {"held_item": &"sitrus_berry", "ability": &"cheek_pouch"})],
		[_mon([&"splash"])]
	)
	_own(battle).hp = 10
	_turn(battle)
	var banners := _said.filter(func(event: WgBattleEvent) -> bool: return event.kind == &"ability")
	assert_int(banners.size()).is_equal(1)


func test_a_berry_with_no_effect_of_its_own_is_eaten_and_used_up_too() -> void:
	var battle := _battle(
		[_mon([&"stuff_cheeks"], {"held_item": &"odd_berry"})], [_mon([&"splash"])]
	)
	_own(battle).hp = 10
	_turn(battle)
	assert_int(_own(battle).hp).is_equal(20)
	assert_str(_own(battle).held_item).is_empty()
	assert_str(_own(battle).kept_item).is_empty()


func test_what_symbiosis_gives_in_its_place_is_kept() -> void:
	var battle := _battle(
		[
			_mon([&"stuff_cheeks"], {"held_item": &"sitrus_berry"}),
			_mon([&"splash"], {"held_item": &"leftovers", "ability": &"symbiosis"})
		],
		[_mon([&"splash"]), _mon([&"splash"])],
		true
	)
	_turn(battle)
	assert_str(_own(battle).held_item).is_equal("leftovers")


func test_stuff_cheeks_can_t_be_chosen_without_a_berry() -> void:
	for item: StringName in [&"", &"leftovers"]:
		var battle := _battle(
			[_mon([&"stuff_cheeks", &"splash"], {"held_item": item})], [_mon([&"splash"])]
		)
		var move := _world.moves.find(&"stuff_cheeks")
		assert_array(BattleField.move_refusal(battle, _own(battle), move)).is_not_empty()
		var said := World.keys(battle.choose(WgBattleChoice.use(0)))
		assert_array(said).contains(["wg.battle.cannot_use_it"])
		# Its berry lost since: it fails.
		(
			assert_bool(_world.battles.procedure_for(move).usable(battle, _own(battle), move))
			. is_false()
		)


func test_the_ai_leaves_out_a_move_refused_and_struggle_comes_with_none_left() -> void:
	var battle := _battle([_mon([&"stuff_cheeks"])], [_mon([&"stuff_cheeks", &"splash"])])
	for draw in 10:
		assert_int(BattleAi.choose(battle, _foe(battle)).move).is_equal(1)
	battle = _battle([_mon([&"stuff_cheeks"])], [_mon([&"stuff_cheeks"])])
	assert_int(BattleAi.choose(battle, _foe(battle)).move).is_equal(-1)
	_turn(battle)
	for battler: WgBattler in [_own(battle), _foe(battle)]:
		assert_str(battler.history.back()["move"].id).is_equal("struggle")


func test_teatime_has_everyone_eat_even_behind_a_doll() -> void:
	var held := {"held_item": &"sitrus_berry"}
	var battle := _battle(
		[_mon([&"teatime"]), _mon([&"splash"], held)],
		[_mon([&"splash"], held), _mon([&"splash"], {"held_item": &"leftovers"})],
		true
	)
	_foe(battle).add_effect(Substitute.new(battle, _foe(battle)))
	var said := _turn(battle)
	assert_int(said.count("wg.battle.teatime")).is_equal(1)
	assert_array(said).not_contains([FAILED])
	for battler: WgBattler in [_ally(battle), _foe(battle)]:
		assert_str(battler.held_item).is_empty()
		assert_bool(battler.ate_berry).is_true()
	assert_str((battle.sides[1][1] as WgBattler).held_item).is_equal("leftovers")


func test_teatime_with_no_berry_does_nothing() -> void:
	var battle := _battle([_mon([&"teatime"])], [_mon([&"tackle"], {"held_item": &"leftovers"})])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.nothing"])
	assert_array(said).not_contains(["wg.battle.teatime"])


# --- Corrosive Gas -------------------------------------------------------------


func test_corrosive_gas_melts_the_items_around_it_till_the_battle_s_end() -> void:
	var held := {"held_item": &"leftovers"}
	var battle := _battle(
		[_mon([&"corrosive_gas"], held), _mon([&"splash"], held)],
		[_mon([&"splash"], held), _mon([&"splash"])],
		true
	)
	_turn(battle)
	assert_array(World.keys(_said)).contains(["wg.battle.corroded.at_wild", "wg.battle.corroded"])
	assert_str(_own(battle).held_item).is_equal("leftovers")
	for battler: WgBattler in [_ally(battle), _foe(battle)]:
		assert_str(battler.held_item).is_empty()
		# Neither Recycle nor Harvest gets it back; the battle's end does.
		assert_str(battler.used_up_item).is_empty()
		assert_str(battler.kept_item).is_equal("leftovers")


func test_corrosive_gas_leaves_a_sticky_hold_s_item() -> void:
	var battle := _battle(
		[_mon([&"corrosive_gas"]), _mon([&"splash"])],
		[
			_mon([&"splash"], {"held_item": &"leftovers", "ability": &"sticky_hold"}),
			_mon([&"splash"], {"held_item": &"leftovers"})
		],
		true
	)
	assert_array(_turn(battle)).not_contains([FAILED])
	assert_str(_foe(battle).held_item).is_equal("leftovers")
	assert_str((battle.sides[1][1] as WgBattler).held_item).is_empty()


func test_corrosive_gas_fails_with_no_item_to_melt() -> void:
	for made: Array in [
		[&"", &"", false], [&"leftovers", &"sticky_hold", false], [&"leftovers", &"", true]
	]:
		var battle := _battle(
			[_mon([&"corrosive_gas"])],
			[_mon([&"splash"], {"held_item": made[0], "ability": made[1]})]
		)
		if made[2]:
			_foe(battle).add_effect(Substitute.new(battle, _foe(battle)))
		assert_array(_turn(battle)).contains([FAILED])
		assert_str(_foe(battle).held_item).is_equal(String(made[0]))


# --- Doodle --------------------------------------------------------------------


func test_doodle_gives_its_user_and_its_ally_the_target_s_ability() -> void:
	var battle := _battle(
		[_mon([&"doodle"]), _mon([&"splash"], {"ability": &"sturdy"})],
		[_mon([&"splash"], {"ability": &"levitate"}), _mon([&"splash"])],
		true
	)
	var said := _turn(battle)
	assert_str(_own(battle).ability).is_equal("levitate")
	assert_str(_ally(battle).ability).is_equal("levitate")
	assert_int(said.count("wg.battle.acquired")).is_equal(2)
	# Both have it now.
	assert_array(_turn(battle)).contains([FAILED])


func test_doodle_leaves_an_ability_that_can_t_change_and_fails_on_one_not_given() -> void:
	var battle := _battle(
		[_mon([&"doodle"]), _mon([&"splash"], {"ability": &"multitype"})],
		[_mon([&"splash"], {"ability": &"levitate"}), _mon([&"splash"])],
		true
	)
	_turn(battle)
	assert_str(_own(battle).ability).is_equal("levitate")
	assert_str(_ally(battle).ability).is_equal("multitype")
	battle = _battle([_mon([&"doodle"])], [_mon([&"splash"], {"ability": &"multitype"})])
	assert_array(_turn(battle)).contains([FAILED])
	assert_str(_own(battle).ability).is_empty()


# --- Dragon Cheer --------------------------------------------------------------


## A double, the player's ally of `species`, cheered.
func _cheered(species: StringName) -> WgBattle:
	var battle := _battle(
		[_mon([&"dragon_cheer"]), _mon([&"splash"], {}, species)],
		[_mon([&"splash"]), _mon([&"splash"])],
		true
	)
	_turn(battle)
	return battle


func _stages(battler: WgBattler) -> int:
	var effect := battler.effect(&"focus_energy")
	return effect.critical_count_modifier(battler, null, null) if effect != null else 0


func test_dragon_cheer_gives_its_ally_a_critical_stage_two_to_a_dragon() -> void:
	var drake := WgSpecies.new()
	drake.id = &"drakemon"
	drake.name = "Drakemon"
	var form := WgSpeciesForm.new()
	form.types.assign([&"dragon"])
	for stat in WgPokemon.STATS:
		form.base_stats[stat] = 100
	form.female_rate = -1.0
	drake.forms.append(form)
	_world.species.register(drake)
	var battle := _cheered(&"plainmon")
	assert_int(_stages(_ally(battle))).is_equal(1)
	assert_int(_stages(_own(battle))).is_equal(0)
	assert_array(World.keys(_said)).contains(["wg.battle.focused"])
	# Read once: a type changed since changes nothing.
	_ally(battle).types.assign([&"dragon"])
	assert_int(_stages(_ally(battle))).is_equal(1)
	assert_array(_turn(battle)).contains([FAILED])
	battle = _cheered(&"drakemon")
	assert_int(_stages(_ally(battle))).is_equal(2)


func test_dragon_cheer_fails_with_no_ally_or_one_focused_already() -> void:
	var battle := _battle([_mon([&"dragon_cheer"])], [_mon([&"splash"])])
	assert_array(_turn(battle)).contains([FAILED])
	assert_int(_stages(_foe(battle))).is_equal(0)
	battle = _battle(
		[_mon([&"dragon_cheer"]), _mon([&"splash"])], [_mon([&"splash"]), _mon([&"splash"])], true
	)
	_ally(battle).add_effect(FocusEnergy.new(battle, _ally(battle)))
	assert_array(_turn(battle)).contains([FAILED])
	assert_int(_stages(_ally(battle))).is_equal(2)


func test_dragon_cheer_is_passed_and_copied_with_its_own_stages() -> void:
	var battle := _cheered(&"plainmon")
	# To a Dragon type too: its stages, not its taker's.
	_own(battle).types.assign([&"dragon"])
	var passed := _ally(battle).effect(&"focus_energy").on_baton_pass(battle, _own(battle))
	assert_int(passed.critical_count_modifier(_own(battle), null, null)).is_equal(1)
	# Psych Up takes it in place of its own.
	_foe(battle).add_effect(FocusEnergy.new(battle, _foe(battle)))
	var move := _world.moves.find(&"copycat_mind")
	var aimed: Array[WgBattler] = [_ally(battle)]
	_world.battles.procedure_for(move).proceed(battle, _foe(battle), move, aimed)
	assert_int(_stages(_foe(battle))).is_equal(1)


# --- The AI --------------------------------------------------------------------


func test_the_ai_weighs_low_a_move_that_would_fail() -> void:
	var known := [&"clangorous_soul", &"fillet_away", &"stuff_cheeks", &"dragon_cheer"]
	var battle := _battle([_mon([&"splash"])], [_mon(known, {"held_item": &"sitrus_berry"})])
	var foe := _foe(battle)
	for id: StringName in [&"clangorous_soul", &"fillet_away", &"stuff_cheeks"]:
		assert_float(_weight(battle, id)).is_greater(0.8)
	foe.hp = 1
	foe.held_item = &""
	for id: StringName in known:
		assert_float(_weight(battle, id)).is_less(0.5)


func test_the_ai_weighs_dragon_cheer_by_its_allies() -> void:
	var battle := _battle(
		[_mon([&"splash"]), _mon([&"splash"])], [_mon([&"dragon_cheer"]), _mon([&"splash"])], true
	)
	assert_float(_weight(battle, &"dragon_cheer")).is_greater(0.8)
	var ally: WgBattler = battle.sides[1][1]
	ally.add_effect(FocusEnergy.new(battle, ally))
	assert_float(_weight(battle, &"dragon_cheer")).is_less(0.5)


func test_the_ai_weighs_the_team_s_heals_by_the_hp_they_give() -> void:
	var battle := _battle(
		[_mon([&"splash"]), _mon([&"splash"])],
		[_mon([&"life_dew", &"jungle_healing"]), _mon([&"splash"])],
		true
	)
	var foe := _foe(battle)
	var ally: WgBattler = battle.sides[1][1]
	assert_float(_weight(battle, &"life_dew")).is_equal(0.0)
	foe.hp = 1
	assert_float(_weight(battle, &"life_dew")).is_equal_approx(0.5, 0.001)
	ally.hp = 1
	ally.status = &"burn"
	assert_float(_weight(battle, &"life_dew")).is_equal_approx(1.0, 0.001)
	assert_float(_weight(battle, &"jungle_healing")).is_equal_approx(2.0, 0.001)
	foe.add_effect(HealBlock.new())
	assert_float(_weight(battle, &"life_dew")).is_equal_approx(0.5, 0.001)
