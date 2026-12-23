extends GdUnitTestSuite

# A count and marks on a battler (design 41, batch 28): Stockpile, Spit
# Up, Swallow, Ingrain, Nightmare, Telekinesis, Miracle Eye, Electrify,
# Powder.

const World := preload("res://tests/support/battle_world.gd")
const MoreProcedures := preload("res://addons/wildgrass/battle/more_procedures.gd")
const StockpileMove := preload("res://addons/wildgrass/battle/procedures/stockpile.gd")
const IngrainMove := preload("res://addons/wildgrass/battle/procedures/ingrain.gd")
const NightmareMove := preload("res://addons/wildgrass/battle/procedures/nightmare.gd")
const TelekinesisMove := preload("res://addons/wildgrass/battle/procedures/telekinesis.gd")
const Foresight := preload("res://addons/wildgrass/battle/procedures/foresight.gd")
const ElectrifyMove := preload("res://addons/wildgrass/battle/procedures/electrify.gd")
const PowderMove := preload("res://addons/wildgrass/battle/procedures/powder.gd")
const Stockpile := preload("res://addons/wildgrass/battle/effects/stockpile.gd")
const Ingrain := preload("res://addons/wildgrass/battle/effects/ingrain.gd")
const Nightmare := preload("res://addons/wildgrass/battle/effects/nightmare.gd")
const Telekinesis := preload("res://addons/wildgrass/battle/effects/telekinesis.gd")
const MagnetRise := preload("res://addons/wildgrass/battle/effects/magnet_rise.gd")
const Electrify := preload("res://addons/wildgrass/battle/effects/electrify.gd")
const Powder := preload("res://addons/wildgrass/battle/effects/powder.gd")
const Gravity := preload("res://addons/wildgrass/battle/effects/gravity.gd")
const MagicCoat := preload("res://addons/wildgrass/battle/effects/magic_coat.gd")
const BattleChoosing := preload("res://addons/wildgrass/battle/battle_choosing.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const StudioBattleTexts := preload("res://addons/wildgrass/studio/studio_battle_texts.gd")

var _world: World


## An effect taking every added effect's chance away.
class NoChance:
	extends WgBattleEffect

	func effect_chance_modifier(_move: WgMove) -> float:
		return 0.0


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	for move: Array in [
		[&"stockpile", &"normal", &"user", []],
		[&"swallow", &"normal", &"user", [&"heal"]],
		[&"ingrain", &"grass", &"user", []],
		[&"nightmare", &"ghost", &"adjacent_pokemon", []],
		[&"telekinesis", &"psychic", &"adjacent_pokemon", [&"reflectable"]],
		[&"miracle_eye", &"psychic", &"adjacent_pokemon", [&"reflectable"]],
		[&"electrify", &"electric", &"adjacent_pokemon", []],
		[&"powder", &"bug", &"adjacent_pokemon", [&"powder", &"reflectable"]],
	]:
		_world._move(
			move[0],
			move[1],
			status,
			0,
			{"accuracy": 0, "target": move[2], "effect": move[0], "flags": move[3]}
		)
	var spit := {"effect": &"split_up", "flags": [&"contact"]}
	_world._move(&"spit_up", &"normal", WgMove.Category.SPECIAL, 0, spit)
	_world._move(&"mind_ray", &"psychic", WgMove.Category.SPECIAL, 50)
	var helmet := WgItem.new()
	helmet.id = &"rocky_helmet"
	helmet.name = "Rocky Helmet"
	helmet.battle_usable = true
	_world.items.register(helmet)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, species := &"plainmon", more := {}) -> WgPokemon:
	return _world.make(species, known, 50, more)


## A wild battle started, the player's first faster unless `slower`.
func _battle(own: Array, foe: Array, slower := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.start()
	battle.events.clear()
	for battler: WgBattler in battle.fighting():
		var fast := (battler.side == 0) != slower
		battler.set_basis(&"speed", 500 if fast else 100)
	return battle


## A turn, the player using its move in `slot`: the events.
func _play(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## A turn, the player using its move in `slot`: the keys said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	return World.keys(_play(battle, slot))


## The values said with `key` in `events`, each time.
static func _values(events: Array[WgBattleEvent], key: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for event in events:
		if event.kind == &"message" and event.key == key:
			found.append(event.values)
	return found


func _procedure(id: StringName) -> WgMoveProcedure:
	return _world.battles.procedure_for(_world.moves.find(id))


func test_the_batch_s_procedures_are_given_to_the_service() -> void:
	var cases := {
		&"stockpile": StockpileMove,
		&"split_up": StockpileMove,
		&"swallow": StockpileMove,
		&"ingrain": IngrainMove,
		&"nightmare": NightmareMove,
		&"telekinesis": TelekinesisMove,
		&"miracle_eye": Foresight,
		&"electrify": ElectrifyMove,
		&"powder": PowderMove,
	}
	for id: StringName in cases:
		var move := WgMove.new()
		move.effect = id
		assert_object(_world.battles.procedure_for(move).get_script()).is_same(cases[id])
		assert_object(MoreProcedures.PROCEDURES[id]).is_same(cases[id])


# --- Stockpile, Spit Up, Swallow ------------------------------------------------


func test_stockpile_counts_to_three_raising_both_defenses_then_fails() -> void:
	var battle := _battle([_mon([&"stockpile"])], [_mon([&"splash"])])
	var own := battle.active(0)
	for count: int in [1, 2, 3]:
		var events := _play(battle)
		assert_array(_values(events, "wg.battle.stockpiled")).is_equal(
			[{"pokemon": own.name(), "count": count}]
		)
		assert_int(own.stages[&"defense"]).is_equal(count)
		assert_int(own.stages[&"special_defense"]).is_equal(count)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.stockpiled"])
	assert_int(own.stages[&"defense"]).is_equal(3)
	assert_int((own.effect(&"stockpile") as Stockpile).count).is_equal(3)


func test_spit_up_takes_back_only_the_stages_stockpile_gave() -> void:
	var battle := _battle([_mon([&"stockpile", &"spit_up"])], [_mon([&"splash"])])
	var own := battle.active(0)
	own.stages[&"defense"] = 5
	_turn(battle)
	_turn(battle)
	assert_int(own.stages[&"defense"]).is_equal(6)
	assert_int(own.stages[&"special_defense"]).is_equal(2)
	var said := _turn(battle, 1)
	assert_array(said).contains(["wg.battle.stockpile.ended"])
	assert_int(own.stages[&"defense"]).is_equal(5)
	assert_int(own.stages[&"special_defense"]).is_equal(0)
	assert_object(own.effect(&"stockpile")).is_null()
	assert_bool(own.effects.any(func(e: WgBattleEffect) -> bool: return e is Stockpile)).is_false()


func test_spit_up_hits_with_100_power_each_then_uses_them_up() -> void:
	var battle := _battle([_mon([&"stockpile", &"spit_up"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	var spit := _world.moves.find(&"spit_up")
	var procedure := _procedure(&"spit_up")
	assert_int(procedure.power_of(battle, own, foe, spit)).is_equal(0)
	_turn(battle)
	_turn(battle)
	assert_int(procedure.power_of(battle, own, foe, spit)).is_equal(200)
	var said := _turn(battle, 1)
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_int(said.find("wg.battle.stockpile.ended")).is_greater(said.find("wg.battle.used"))
	assert_object(own.effect(&"stockpile")).is_null()


func test_spit_up_uses_them_up_with_no_draw_and_stockpile_keeps_the_move_s_own_tests() -> void:
	var battle := _battle([_mon([&"stockpile", &"spit_up"])], [_mon([&"splash"])])
	var own := battle.active(0)
	_turn(battle)
	own.add_effect(NoChance.new())
	_turn(battle, 1)
	assert_object(own.effect(&"stockpile")).is_null()
	battle.config.one_species_moves["stockpile"] = "flamon"
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_object(own.effect(&"stockpile")).is_null()


func test_spit_up_and_swallow_fail_with_nothing_stockpiled() -> void:
	var battle := _battle([_mon([&"spit_up", &"swallow"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.hp = 1
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_array(_turn(battle, 1)).contains(["wg.battle.failed"])
	assert_int(own.hp).is_equal(1)


func test_swallow_gives_back_a_quarter_a_half_or_all_rounded() -> void:
	var swallow := _world.moves.find(&"swallow")
	for case: Array in [[1, 44], [2, 88], [3, 175]]:
		var battle := _battle([_mon([&"swallow"])], [_mon([&"splash"])])
		var own := battle.active(0)
		own.hp = 1
		var pile := Stockpile.new()
		own.add_effect(pile)
		pile.count = case[0]
		var users: Array[WgBattler] = [own]
		_procedure(&"swallow").deal_effect(battle, own, swallow, users)
		assert_int(own.max_hp).is_equal(175)
		assert_int(own.hp).is_equal(mini(1 + case[1], own.max_hp))
		assert_object(own.effect(&"stockpile")).is_null()


func test_swallow_at_full_hp_says_so_and_keeps_the_stockpile() -> void:
	var battle := _battle([_mon([&"stockpile", &"swallow"])], [_mon([&"splash"])])
	var own := battle.active(0)
	_turn(battle)
	var said := _turn(battle, 1)
	assert_array(said).contains(["wg.battle.hp_full"])
	assert_array(said).not_contains(["wg.battle.stockpile.ended"])
	assert_int((own.effect(&"stockpile") as Stockpile).count).is_equal(1)
	assert_int(own.stages[&"defense"]).is_equal(1)


func test_spit_up_s_user_fainting_on_a_rocky_helmet_leaves_nothing_to_use() -> void:
	var foe := _mon([&"splash"], &"plainmon", {"held_item": &"rocky_helmet"})
	var battle := _battle([_mon([&"stockpile", &"spit_up"]), _mon([&"splash"])], [foe])
	var own := battle.active(0)
	_turn(battle)
	own.hp = 1
	var said := _turn(battle, 1)
	assert_bool(own.is_alive()).is_false()
	assert_array(said).not_contains(["wg.battle.stockpile.ended"])


func test_studio_s_stockpile_line_names_its_count() -> void:
	var values := StudioBattleTexts.values()
	for key: String in ["wg.battle.stockpiled", "wg.battle.stockpiled.wild"]:
		assert_dict(values[key]).is_equal({"PKNICK(0000)": "pokemon", "NUM1(0001)": "count"})
	assert_dict(values["wg.battle.stockpile.ended"]).is_equal({"PKNICK(0000)": "pokemon"})


# --- Ingrain ----------------------------------------------------------------------


func test_ingrain_roots_its_user_then_gives_back_a_16th_each_end_of_turn() -> void:
	var battle := _battle([_mon([&"ingrain", &"splash"])], [_mon([&"splash"])])
	var own := battle.active(0)
	own.hp = 1
	var events := _play(battle)
	var said := World.keys(events)
	assert_array(_values(events, "wg.battle.ingrain")).is_equal([{"pokemon": own.name()}])
	assert_int(said.find("wg.battle.ingrain.restored")).is_greater(said.find("wg.battle.ingrain"))
	assert_int(own.hp).is_equal(1 + 175 / 16)
	assert_object(own.effect(&"ingrain")).is_instanceof(Ingrain)
	said = _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.ingrain"])


func test_ingrain_with_a_big_root_gives_back_30_percent_more_nothing_at_full_hp() -> void:
	var battle := _battle(
		[_mon([&"ingrain", &"splash"], &"plainmon", {"held_item": &"big_root"})],
		[_mon([&"splash"])]
	)
	var own := battle.active(0)
	own.hp = 1
	_turn(battle)
	assert_int(own.hp).is_equal(1 + 10 + 3)
	own.hp = own.max_hp
	assert_array(_turn(battle, 1)).not_contains(["wg.battle.ingrain.restored"])


func test_ingrain_holds_its_user_in_not_a_ghost_and_is_passed_by_baton_pass() -> void:
	var battle := _battle([_mon([&"ingrain"]), _mon([&"splash"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	battle.events.clear()
	assert_bool(BattleChoosing.held(battle, own, true)).is_true()
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.ingrain.anchored"])
	foe.add_effect(Ingrain.new())
	assert_bool(BattleChoosing.held(battle, foe, false)).is_true()
	assert_bool(BattleChoosing.held(battle, battle.sides[0][1], false)).is_false()
	own.types.assign([&"ghost"])
	assert_bool(BattleChoosing.held(battle, own, false)).is_false()
	var passed := own.effect(&"ingrain").on_baton_pass(battle, battle.sides[0][1])
	assert_object(passed).is_instanceof(Ingrain)
	assert_str(String(passed.name)).is_equal("ingrain")


func test_ingrain_ends_its_user_s_magnet_rise() -> void:
	var battle := _battle([_mon([&"ingrain"])], [_mon([&"splash"])])
	var own := battle.active(0)
	own.add_effect(MagnetRise.new())
	var said := _turn(battle)
	assert_object(own.effect(&"magnet_rise")).is_null()
	assert_array(said).contains(["wg.battle.magnet_rise.ended"])
	assert_bool(battle.is_grounded(own)).is_true()


# --- Nightmare --------------------------------------------------------------------


func test_nightmare_hurts_a_sleeper_a_quarter_at_each_end_of_turn() -> void:
	var battle := _battle([_mon([&"nightmare", &"splash"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	foe.status = &"sleep"
	var events := _play(battle)
	var said := World.keys(events)
	assert_array(_values(events, "wg.battle.nightmare.wild")).is_equal([{"pokemon": foe.name()}])
	var locked := said.find("wg.battle.nightmare.locked.wild")
	assert_int(locked).is_greater(said.find("wg.battle.nightmare.wild"))
	assert_int(foe.hp).is_equal(175 - 43)
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_int(foe.hp).is_equal(175 - 86)


func test_nightmare_fails_on_one_awake_and_reaches_one_comatose() -> void:
	var battle := _battle([_mon([&"nightmare"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_object(foe.effect(&"nightmare")).is_null()
	foe.ability = &"comatose"
	assert_array(_turn(battle)).contains(["wg.battle.nightmare.wild"])
	assert_int(foe.hp).is_equal(175 - 43)


func test_nightmare_ends_unsaid_once_awake_and_spares_magic_guard() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	foe.status = &"sleep"
	foe.ability = &"magic_guard"
	var dream := Nightmare.new()
	foe.add_effect(dream)
	assert_array(_turn(battle)).not_contains(["wg.battle.nightmare.locked.wild"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_bool(dream.is_dead()).is_false()
	foe.ability = &""
	foe.status = &""
	assert_array(_turn(battle)).not_contains(["wg.battle.nightmare.locked.wild"])
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_object(foe.effect(&"nightmare")).is_null()


func test_nightmare_takes_at_least_1_hp() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	foe.status = &"sleep"
	foe.max_hp = 3
	foe.hp = 3
	foe.add_effect(Nightmare.new())
	_turn(battle)
	assert_int(foe.hp).is_equal(2)


# --- Telekinesis ------------------------------------------------------------------


func test_telekinesis_lifts_its_target_till_the_end_of_the_third_turn() -> void:
	var battle := _battle([_mon([&"telekinesis", &"splash"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	var events := _play(battle)
	assert_array(_values(events, "wg.battle.telekinesis.wild")).is_equal([{"pokemon": foe.name()}])
	assert_bool(battle.is_grounded(foe)).is_false()
	assert_array(_turn(battle, 1)).not_contains(["wg.battle.telekinesis.ended.wild"])
	events = _play(battle, 1)
	assert_array(_values(events, "wg.battle.telekinesis.ended.wild")).is_equal(
		[{"pokemon": foe.name()}]
	)
	assert_object(foe.effect(&"telekinesis")).is_null()


func test_telekinesis_s_target_is_always_hit_but_by_a_one_hit_ko() -> void:
	var battle := _battle([_mon([&"tackle"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.stages[&"evasion"] = 6
	var tackle := _world.moves.find(&"tackle")
	var guillotine := _world.moves.find(&"guillotine")
	assert_float(_procedure(&"tackle").chance_of_hit(battle, own, foe, tackle)).is_less(100.0)
	foe.add_effect(Telekinesis.new())
	assert_float(_procedure(&"tackle").chance_of_hit(battle, own, foe, tackle)).is_equal(-1.0)
	var ohko := _world.battles.procedure_for(guillotine)
	assert_float(ohko.chance_of_hit(battle, own, foe, guillotine)).is_greater_equal(0.0)


func test_telekinesis_fails_under_gravity_or_on_one_held_down() -> void:
	for held: StringName in [&"telekinesis", &"ingrain", &"smack_down", &"gravity"]:
		var battle := _battle([_mon([&"telekinesis"])], [_mon([&"splash"])])
		var foe := battle.active(1)
		if held == &"gravity":
			battle.field_effects.append(Gravity.new())
		else:
			var mark := WgBattleEffect.new()
			mark.name = held
			foe.add_effect(mark)
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.failed"])
		assert_array(said).not_contains(["wg.battle.telekinesis.wild"])


func test_telekinesis_sent_back_on_a_user_held_down_does_nothing_gravity_ends_it() -> void:
	var battle := _battle([_mon([&"telekinesis"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.add_effect(MagicCoat.new())
	own.add_effect(Ingrain.new())
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.telekinesis", "wg.battle.telekinesis.wild"])
	assert_object(own.effect(&"telekinesis")).is_null()
	assert_object(foe.effect(&"telekinesis")).is_null()
	own.effects.clear()
	foe.add_effect(MagicCoat.new())
	_turn(battle)
	assert_object(own.effect(&"telekinesis")).is_not_null()
	var gravity := Gravity.new()
	gravity.ground(battle)
	assert_object(own.effect(&"telekinesis")).is_null()


func test_telekinesis_leaves_out_the_species_it_never_lifts_and_mega_gengar() -> void:
	var battle := _battle([_mon([&"telekinesis"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	var move := _world.moves.find(&"telekinesis")
	var procedure := _procedure(&"telekinesis")
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_false()
	for species: StringName in [&"diglett", &"dugtrio", &"sandygast", &"palossand"]:
		foe.pokemon.species = species
		assert_bool(procedure.is_immune(battle, own, foe, move)).is_true()
	foe.pokemon.species = &"gengar"
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_false()
	foe.mega = true
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_true()
	foe.pokemon.species = &"plainmon"
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_false()


func test_telekinesis_ends_on_a_mega_gengar_after_an_action() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	var lift := Telekinesis.new()
	foe.add_effect(lift)
	foe.mega = true
	lift.on_post_action_event(battle)
	assert_bool(lift.is_dead()).is_false()
	foe.pokemon.species = &"gengar"
	foe.mega = false
	lift.on_post_action_event(battle)
	assert_bool(lift.is_dead()).is_false()
	foe.mega = true
	lift.on_post_action_event(battle)
	assert_bool(lift.is_dead()).is_true()


func test_smack_down_ends_telekinesis_and_baton_pass_passes_it() -> void:
	var battle := _battle([_mon([&"smack_down"]), _mon([&"splash"])], [_mon([&"splash"])])
	var foe := battle.active(1)
	var lift := Telekinesis.new()
	foe.add_effect(lift)
	var passed := lift.on_baton_pass(battle, battle.sides[0][1])
	assert_object(passed).is_instanceof(Telekinesis)
	assert_int(passed.counter).is_equal(3)
	var said := _turn(battle)
	var ended := said.find("wg.battle.telekinesis.ended.wild")
	assert_int(ended).is_greater(-1)
	assert_int(said.find("wg.battle.fell_down.wild")).is_greater(ended)
	assert_object(foe.effect(&"telekinesis")).is_null()
	assert_object(foe.effect(&"smack_down")).is_not_null()


# --- Miracle Eye ------------------------------------------------------------------


func test_miracle_eye_lets_psychic_moves_hit_a_dark_type_and_its_evasion_raised_out() -> void:
	var dark := WgType.new()
	dark.id = &"dark"
	dark.name = "dark"
	_world.types.register(dark)
	_world.types.find(&"psychic").damage[&"dark"] = 0.0
	var battle := _battle([_mon([&"miracle_eye", &"mind_ray"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.types.assign([&"dark"])
	var ray := _world.moves.find(&"mind_ray")
	foe.stages[&"evasion"] = 3
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, ray)).is_equal(50.0)
	assert_float(BattleFormulas.type_factor(battle, &"psychic", foe)).is_equal(0.0)
	var events := _play(battle)
	assert_array(_values(events, "wg.battle.identified.wild")).is_equal([{"pokemon": foe.name()}])
	assert_float(BattleFormulas.type_factor(battle, &"psychic", foe)).is_equal(1.0)
	assert_float(BattleFormulas.chance_of_hit(battle, own, foe, ray)).is_equal(100.0)
	assert_object(foe.effect(&"foresight")).is_null()
	# Said again, one effect still.
	assert_array(_turn(battle)).contains(["wg.battle.identified.wild"])
	var marks := foe.effects.filter(
		func(e: WgBattleEffect) -> bool: return e.name == &"miracle_eye"
	)
	assert_int(marks.size()).is_equal(1)


func test_a_prankster_s_miracle_eye_reaches_a_dark_type_not_its_foresight() -> void:
	var battle := _battle([_mon([&"miracle_eye"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.ability = &"prankster"
	foe.types.assign([&"dark"])
	var eye := _world.moves.find(&"miracle_eye")
	assert_bool(_procedure(&"miracle_eye").is_immune(battle, own, foe, eye)).is_false()
	var sight := _world.moves.find(&"foresight")
	assert_bool(_procedure(&"foresight").is_immune(battle, own, foe, sight)).is_true()
	own.ability = &""
	assert_bool(_procedure(&"foresight").is_immune(battle, own, foe, sight)).is_false()


# --- Electrify --------------------------------------------------------------------


func test_electrify_turns_its_target_s_moves_electric_this_turn() -> void:
	var battle := _battle([_mon([&"electrify"], &"mudmon")], [_mon([&"tackle"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	var events := _play(battle)
	assert_array(_values(events, "wg.battle.electrify.wild")).is_equal([{"pokemon": foe.name()}])
	assert_array(World.keys(events)).contains(["wg.battle.no_effect"])
	assert_int(own.hp).is_equal(own.max_hp)
	assert_object(foe.effect(&"electrify")).is_null()
	var tackle := _world.moves.find(&"tackle")
	var mark := Electrify.new()
	foe.add_effect(mark)
	var none: Array[WgBattler] = []
	assert_str(String(mark.on_move_type_change(battle, own, none, tackle, &"normal"))).is_equal(
		"normal"
	)
	assert_str(String(mark.on_move_type_change(battle, foe, none, tackle, &"normal"))).is_equal(
		"electric"
	)


func test_electrify_fails_on_a_target_that_has_moved_and_leaves_one_electrified() -> void:
	var battle := _battle([_mon([&"electrify"])], [_mon([&"splash"])], true)
	var own := battle.active(0)
	var foe := battle.active(1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_object(foe.effect(&"electrify")).is_null()
	var move := _world.moves.find(&"electrify")
	var procedure := _procedure(&"electrify")
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_false()
	foe.add_effect(Electrify.new())
	assert_bool(procedure.is_immune(battle, own, foe, move)).is_true()


func test_a_target_moved_is_one_whose_order_came_before() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"splash"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	own.attack_order = 1
	foe.attack_order = 0
	assert_bool(ElectrifyMove.moved(own, foe)).is_true()
	assert_bool(ElectrifyMove.moved(foe, own)).is_false()
	foe.attack_order = 1
	assert_bool(ElectrifyMove.moved(own, foe)).is_false()
	foe.attack_order = -1
	own.attack_order = 0
	assert_bool(ElectrifyMove.moved(own, foe)).is_false()


# --- Powder -----------------------------------------------------------------------


func test_powder_makes_its_target_s_fire_move_explode_a_quarter_of_its_hp() -> void:
	var battle := _battle([_mon([&"powder"])], [_mon([&"ember"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	var events := _play(battle)
	var said := World.keys(events)
	assert_array(_values(events, "wg.battle.powder.wild")).is_equal([{"pokemon": foe.name()}])
	var used := said.rfind("wg.battle.used.wild")
	assert_int(used).is_greater(said.find("wg.battle.powder.wild"))
	assert_int(said.find("wg.battle.powder.exploded")).is_equal(used + 1)
	assert_array(_values(events, "wg.battle.powder.exploded")).is_equal(
		[{"move": _world.moves.find(&"ember").name}]
	)
	assert_int(foe.hp).is_equal(175 - 43)
	assert_int(own.hp).is_equal(own.max_hp)
	assert_object(foe.effect(&"powder")).is_null()


func test_powder_leaves_other_moves_and_takes_at_least_1_hp() -> void:
	var battle := _battle([_mon([&"splash"])], [_mon([&"tackle"])])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.add_effect(Powder.new())
	_turn(battle)
	assert_int(own.hp).is_less(own.max_hp)
	assert_int(foe.hp).is_equal(foe.max_hp)
	var dust := Powder.new()
	foe.add_effect(dust)
	foe.max_hp = 3
	foe.hp = 3
	var none: Array[WgBattler] = []
	var ember := _world.moves.find(&"ember")
	assert_str(String(dust.on_move_prevention_user(battle, foe, none, ember))).is_equal(
		String(WgBattleEffect.PREVENT)
	)
	assert_int(foe.hp).is_equal(2)


func test_powder_doesn_t_affect_a_grass_type() -> void:
	var battle := _battle([_mon([&"powder"])], [_mon([&"ember"], &"leafmon")])
	var own := battle.active(0)
	var foe := battle.active(1)
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.no_effect.wild"])
	assert_object(foe.effect(&"powder")).is_null()
	var move := _world.moves.find(&"powder")
	assert_bool(_procedure(&"powder").is_immune(battle, own, own, move)).is_false()
	own.types.assign([&"grass"])
	assert_bool(_procedure(&"powder").is_immune(battle, own, own, move)).is_false()
	assert_bool(_procedure(&"powder").is_immune(battle, foe, own, move)).is_true()
	foe.types.assign([&"dark"])
	assert_bool(_procedure(&"powder").is_immune(battle, own, foe, move)).is_false()
	own.ability = &"prankster"
	assert_bool(_procedure(&"powder").is_immune(battle, own, foe, move)).is_true()


func test_powder_fails_on_a_target_that_has_moved_or_is_covered() -> void:
	var battle := _battle([_mon([&"powder"])], [_mon([&"splash"])], true)
	var foe := battle.active(1)
	assert_array(_turn(battle)).contains(["wg.battle.failed"])
	assert_object(foe.effect(&"powder")).is_null()
	battle = _battle([_mon([&"powder"])], [_mon([&"splash"])])
	foe = battle.active(1)
	foe.add_effect(Powder.new())
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.powder.wild"])
